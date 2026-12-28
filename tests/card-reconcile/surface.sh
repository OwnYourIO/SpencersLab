#!/usr/bin/env bash
# cf-140 C06 — the agent-card-reconcile surface suite (the pivot's agent +
# loop file + wake re-target + gate liveness set). Pins chunks/C06.md
# "## Tests" r1-r6:
#
#   r1 the agent source + generated mirror exist; the frontmatter deny-all
#      baseline + the granted rows (question allowed — hard rule, dev-boards*
#      single grant, execute, the four opencode-api session rows, the
#      pipeline_reconcile_state + pipeline_status pair with claim/release
#      absent — cf-194 C03, edit denied,
#      subagents denied) + the MUST-load skill trio + the compaction paragraph
#      pinning the card-runner-hook shape directly. DESIGNED RED at this tip:
#      the live file still carries the pre-C15 pipeline-locks-hook wording —
#      C15's re-home moves the mechanics home into card-runner and C16's
#      sweep re-points the paragraph; green when both have landed (the
#      heading stays, and the full handoff variant is pinned by the C16
#      N12 arm in agent-narratives).
#   r2 the loop file frontmatter family shape (N8-style: recognized keys,
#      no unknowns, the five decided fields) + the model literal (the Q-A-
#      ruled radiance runner, moves only by a fresh owner ruling) + the
#      owner-legs comment tokens (loopFingerprint / retire / human-owned).
#   r3 body tokens: proxy-forward + the delegated marker + the self-mark
#      metadata.pipelineDispatcher (the marker KEY is retained by plan ruling)
#      + "exactly one Reconcile iteration".
#   r4 the gate-script FOUR-name pin (the final post-Q-B liveness set; C17
#      retired the dispatcher conjunct with its agent) with the
#      fabricated-strip control.
#   r5 WAKE_AGENTS parity, A15-style three-way normalize: CARD-RUNNER's
#      constant (the C15 re-home surface — the arm is era-gated on the
#      card-runner file: skipped pre-C15, engaged after; it never reads
#      the lease-era plugin's wake surface, which dies with the file)
#      == the wake loop file's agent set, ONE name (the reconciler alone;
#      post-Q-B a second member is the retired dispatcher creeping back, a
#      missing member is a dead wake); every wake agent is gate-counted (a
#      rename silently drops the session from the gate's liveness count —
#      the same-commit law); the wake agent's name lands in the boards skill
#      (the Reconcile section — C07's); the fabricated-drift control widens
#      the roster with a phantom and must redden. DESIGNED RED at this tip:
#      the C15 re-home + the C17 collapse (the two-name transition set to
#      the one-name final) are both unlanded; green only when both have.
#   r6 the card-runner injection roster (C04's BOARD_COORD_AGENTS) includes
#      agent-card-reconcile.
#
# The node-side twin (the wake parity behavior + the HANDOFF_FULL_AGENTS
# gain) lives in tests/opencode/card-runner-{core,registry}.test.ts W3/X3
# (the C15 re-home; the lease test families retired with the plugin)
# and the X2 FULL-array extension (C06 AC3/AC6). The test re-pins the
# chunk names for other suites (agent-perms A16 count + A22 grant arm,
# multi-repo t2 quint, dispatcher C6) are those suites' own edits; the
# noop-marker N4/N8 and provider-loops re-pins are LEDGERED suites this
# author never edits — their C06 re-pin lands via the hand-back ledger.
#
# Red posture at the cf-140 C07 tip (measured 2026-11-26; the arm states are
# unchanged from the C06 tip — C07's only agent-file change is the body's
# B1 order line, which r3's token set does not key on): r1 red — the
# compaction paragraph carries the pre-C15 pipeline-locks-hook wording; C16's
# sweep re-points it (designed red). r5 red — the C15 re-home + C17 collapse
# window (above). r2/r3/r4/r6 green — the C06 dev surface has landed (the agent
# + loop file exist, the gate is the FIVE-name transition set, card-runner
# exists and carries the reconciler in its injection roster).
#
# Offline-deterministic text pins; no server, no board call.
#
# cf-254 test wave (2026-12-12, AD-254 item 2): contract.py gains the HANDOFF
# verdict arms — effective ALLOW for ticket-folder HANDOFF.md and
# HANDOFF-runbook.md, and the cf-196 C02 boundary re-pin (non-named paths keep
# deny). r1 is the DESIGNED RED until C01 dev lands the scoped `edit
# .agents/plans/**/HANDOFF*.md` allow in source AND mirror; r2..r6 unchanged.
#
# Usage:
#   bash tests/card-reconcile/surface.sh           # r1..r6
#   bash tests/card-reconcile/surface.sh r4 r5     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
LOOPR=".agents/loops/card-reconcile.md"
GATE=scripts/agent-coord-gate.sh
CR=".opencode/plugin/card-runner/index.ts"
CR_PLUGIN=".opencode/plugin/card-runner/index.ts"
CR_DIR=".opencode/plugin/card-runner"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
RUNNER="gpu-ai/qwen3.8-flash-next-radiance-long-context"   # cf-178 rulings 5 + 6, 2026-12-07 (D35)

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1"; }

TMP=$(mktemp -d /tmp/opencode/card-reconcile-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8; do WANT["r$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^r[1-8]$ ]] || fail "unknown check id '$a' (expected r1..r8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# The frontmatter accessor: sources nest under opencode:, generated mirrors
# are flat — read nested-then-flat (the A20/A18 pairsync normalization) or
# the mirror run fails for shape, not for content.
cat >"$TMP/contract.py" <<'PY'
import fnmatch, re, sys, yaml

path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
if not m:
    print("no YAML frontmatter — the agent file must parse"); sys.exit(1)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = (outer.get("permissions") or fm.get("permissions") or [])
mode = outer.get("mode", fm.get("mode"))
color = outer.get("color", fm.get("color"))
errs = []

def row(a, r, e):
    return {"action": a, "resource": r, "effect": e}

def has(w):
    return w in perms

def idx(w):
    return next((i for i, p in enumerate(perms) if p == w), None)

if fm.get("name") != "agent-card-reconcile":
    errs.append(f"name is {fm.get('name')!r}, want agent-card-reconcile")
if mode != "primary":
    errs.append(f"mode is {mode!r}, want primary")
if not re.match(r"^#[0-9a-fA-F]{6}$", str(color or "")):
    errs.append(f"color {color!r} is not a #RRGGBB literal")
if not perms or perms[0] != row("*", "*", "deny"):
    errs.append("deny-all baseline missing as the first row")
READ_ALL = row("read", "*", "allow")
ENVD, ENVD2 = row("read", "*.env", "deny"), row("read", "*.env.*", "deny")
i_read, i_env, i_env2 = idx(READ_ALL), idx(ENVD), idx(ENVD2)
if i_read is None:
    errs.append("no single `read *` allow (the D12 base shape: all context files)")
if i_env is None or i_env2 is None:
    errs.append("the *.env / *.env.* read denies are gone (the only read exclusion)")
elif i_env < i_read or i_env2 < i_read:
    errs.append("env denies sit BEFORE the read-* allow — last-match-wins would let env reads through")
for w in [row("skill", "*", "allow"), row("question", "*", "allow"), row("execute", "*", "allow")]:
    if not has(w):
        errs.append(f"missing {w['action']} '*' allow (the hard rule: question must stay explicit)")
db = [i for i, p in enumerate(perms) if p.get("action") == "dev-boards*"]
if len(db) != 1 or perms[db[0]] != row("dev-boards*", "*", "allow"):
    errs.append("the single dev-boards* MCP allow (hyphen spelling, resource '*') is broken — the reconciler WRITES the board, bounded by doctrine")
if any(p.get("action") == "dev*" for p in perms):
    errs.append("a broad dev* allow appeared (narrow dev-boards* only)")
if any(str(p.get("action", "")).startswith("admin-") and p.get("effect") == "allow" for p in perms):
    errs.append("an admin-* MCP allow row exists (the tier stays denied by the baseline)")
# cf-194 C03 (D22/D23) — the tool surface this card's blocker is about. The
# reconcile session reads session state and reconciles it, so it holds EXACTLY
# pipeline_reconcile_state + pipeline_status, in the plugin's verbDefinitions()
# declaration order (registry.ts :359 then :382), sitting after the dev-boards*
# row and before the shell '*' deny so last-match-wins cannot bury them.
# pipeline_claim and pipeline_release stay ABSENT by doctrine: the reconciler
# never registers a run and never retires one — the spawned coord performs the
# registration, so the registered holder stays the working session and a claim
# row here would let the walker own a card (the "Executing membership is the
# ownership test" law). Pre-C03 this block asserted NOTHING about pipeline_*
# rows: the grant pin was silent on the very surface the card is about, which is
# how a four-verb plugin coexisted with a zero-row reconcile agent for six days.
PIPE = [row("pipeline_reconcile_state", "*", "allow"), row("pipeline_status", "*", "allow")]
pipe = [p for p in perms if str(p.get("action", "")).startswith("pipeline_")]
for w in PIPE:
    n = pipe.count(w)
    if n != 1:
        errs.append(f"pipeline_* row {w['action']} appears {n} times, want exactly the one allow (resource '*', effect 'allow')")
if sorted(p.get("action") for p in pipe) != sorted(w["action"] for w in PIPE):
    errs.append(f"the pipeline_* grant is {sorted(str(p.get('action')) for p in pipe)}, want exactly "
                f"{sorted(w['action'] for w in PIPE)} — a pipeline_claim or pipeline_release row on the "
                f"reconciler breaks the ownership test (D22: the spawned coord is the registered holder)")
ipi = [i for i, p in enumerate(perms) if p in PIPE]
if len(ipi) == 2 and perms[ipi[0]] != PIPE[0]:
    errs.append("the pipeline_* rows swapped order (reconcile_state must precede status — the plugin's declaration order)")
i_shell_deny_c03 = idx(row("shell", "*", "deny"))
if len(ipi) == 2:
    if db and ipi[0] < db[0]:
        errs.append("the pipeline_* block precedes the dev-boards* row — the grant follows its board anchor")
    if i_shell_deny_c03 is not None and ipi[1] > i_shell_deny_c03:
        errs.append("a pipeline_* row sits AFTER the shell '*' deny — outside the tool-grant block the rows are grouped in")
# C06 base four, order pinned — the dispatcher's rows (spawns are TOP-LEVEL
# sessions via the API). The C10 extension (form-delete / form-post /
# interrupt) is the SAME staged form A22 pins (agent-perms): pattern-anchored
# classes, all-or-nothing — the chunk names the shapes, the exact resource
# strings are dev's, so the pin tracks grant-string drift by pattern rather
# than by literal and the two arms cannot fork on the next grant change.
API = [row("shell", "opencode api get /api/session*", "allow"),
       row("shell", "opencode api patch /api/session/*", "allow"),
       row("shell", "opencode api post /api/session*", "allow"),
       row("shell", "opencode api post /api/session/*", "allow")]
api = [p for p in perms if p.get("action") == "shell" and str(p.get("resource", "")).startswith("opencode api")]
bi = [idx(w) for w in API]
if any(i is None for i in bi):
    errs.append(f"missing C06 base API row(s): {[w['resource'] for w, i in zip(API, bi) if i is None]} (the dispatcher's rows — spawns are TOP-LEVEL sessions via the API)")
elif bi != sorted(bi):
    errs.append("the C06 base API rows changed relative order (the order is the grant contract)")
EXT_PATS = ("opencode api delete /api/session*/form*", "opencode api post /api/session*/form*", "opencode api post /api/session*/interrupt*")
def ext_class(res):
    for i, pat in enumerate(EXT_PATS):
        if fnmatch.fnmatchcase(res, pat):
            return i
    return None
ext = {i: [] for i in range(3)}
other_api = []
AGENT_DENY = row("shell", "opencode api post /api/session*/agent*", "deny")
deny_pos = [i for i, p in enumerate(perms) if p == AGENT_DENY]
if len(deny_pos) != 1:
    errs.append(f"AD-504 C01 B1: want exactly one /agent* deny row, found {len(deny_pos)}")
elif bi[2] is None or bi[3] is None or deny_pos[0] <= max(bi[2], bi[3]):
    errs.append("AD-504 C01 B1: the /agent* deny must sit AFTER both generic post rows — last-match-wins makes a deny above them dead code")
for p in api:
    r = str(p.get("resource", ""))
    if any(r == w["resource"] for w in API) or r == AGENT_DENY["resource"]:
        continue
    c = ext_class(r)
    if c is None:
        other_api.append(r)
    else:
        ext[c].append(r)
if other_api:
    errs.append(f"out-of-class API rows: {other_api} (the C10 extension is exactly the form-delete / form-post / interrupt shapes — the staged A22 form)")
if any(ext[i] for i in range(3)) and not all(ext[i] for i in range(3)):
    missing = [n for n, i in zip(("form-delete", "form-post", "interrupt"), range(3)) if not ext[i]]
    errs.append(f"partial C10 extension — missing {missing} (the breach leg needs all three: the Form cancel, the Form post, the interrupt)")
if not all(p.get("effect") == "allow" for p in api if p != AGENT_DENY):
    errs.append("an API row is not an allow row (the one AD-504 C01 B1 /agent* deny excepted)")
def shell_verdict(resource):
    out = None
    for p in perms:
        if p.get("action") == "shell" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out or "deny"
if shell_verdict("opencode api post /api/session/ses_x/agent") != "deny":
    errs.append("AD-504 C01 B1: effective verdict for /api/session/ses_x/agent is not deny — the /agent* deny must win over the generic post rows")
for cmd in ("opencode api post /api/session/ses_x/prompt", "opencode api post /api/session/ses_x/form",
            "opencode api post /api/session/ses_x/interrupt", "opencode api post /api/session"):
    if shell_verdict(cmd) != "allow":
        errs.append(f"AD-504 C01 B1: effective verdict for {cmd} is not allow — the deny must be scoped to the switch sub-path only")
SHELL_DENY = row("shell", "*", "deny")
i_sd = idx(SHELL_DENY)
if i_sd is None:
    errs.append("no shell '*' deny before the one-row exceptions")
else:
    for w in [row("shell", "date *", "allow"), row("shell", "ls", "allow"),
             row("shell", "ls *", "allow"), row("shell", "pwd", "allow"),
             row("shell", "pwd *", "allow")]:
        i = idx(w)
        if i is None:
            errs.append(f"missing shell allow row {w['resource']!r}")
        elif i < i_sd:
            errs.append(f"shell allow {w['resource']!r} sits BEFORE the shell '*' deny — the catch-all would swallow it")
    for p in api:
        i = idx(p)
        if i is not None and i < i_sd:
            errs.append(f"API row {p['resource']!r} sits BEFORE the shell '*' deny — the catch-all would swallow it")
for w in [row("edit", "*", "deny"), row("subagent", "*", "deny")]:
    if not has(w):
        errs.append(f"missing {w['action']} '*' deny (no subagent roster — spawns are TOP-LEVEL sessions via the API; no file writes)")

def read_verdict(resource):
    out = None
    for p in perms:
        if p.get("action") == "read" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out or "deny"

if read_verdict(".env") != "deny" or read_verdict("app.env.production") != "deny":
    errs.append("EFFECTIVE read of an env file is not deny (the D12 order broken in fact, not just text)")
if read_verdict("AGENTS.md") != "allow" or read_verdict(".opencode/opencode.jsonc") != "allow":
    errs.append("EFFECTIVE read of context files (AGENTS.md / opencode.jsonc) is not allow")

def edit_verdict(resource):
    out = None
    for p in perms:
        if p.get("action") == "edit" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out or "deny"

# cf-196 C02: the reconciler (board family) may maintain the tracked rules-import
# artifact FILE. The scoped `edit charts/wekan/rules/**` allow must be the EFFECTIVE
# verdict on that path while the catch-all keeps swallowing everything else — proven
# under the file's own documented last-match-wins ordering law (so the allow row must
# ride AFTER the `edit '*' deny` catch-all to win, exactly as the env read-denies ride
# after the read-* allow). Era-gated like this suite's r5: when no scoped edit row
# exists yet (pre-C02) the leg stands down — C01 keeps the reconciler green; once C02
# lands the row, its POSITION and EFFECTIVENESS are pinned. That a board-coord or
# agent-board source is missing the row entirely is caught by the rulesync-surface c26
# shape check and the reviewer's criterion-7 grep, not here.
HAS_SCOPED_EDIT = any(p.get("action") == "edit" and str(p.get("resource", "")) == "charts/wekan/rules/**"
                      for p in perms)
if HAS_SCOPED_EDIT:
    if edit_verdict("charts/wekan/rules/board-rules-v12.99-kickoff-merge.json") != "allow":
        errs.append("the scoped charts/wekan/rules/** edit grant is present but not the EFFECTIVE edit verdict for the artifact path — last-match-wins puts the allow AFTER the edit '*' deny catch-all, else the catch-all swallows it (cf-196 C02)")
    if edit_verdict("services/home/prod/values.yaml") != "deny" or edit_verdict("charts/vllm/values.yaml") != "deny":
        errs.append("EFFECTIVE edit of a non-rules path is not deny — the edit '*' catch-all must keep swallowing everything the scoped grant does not name (cf-196 C02 boundary)")
# AD-254 item 2 (cf-254 C01): the reconciler's SECOND scoped edit grant — the
# ticket-folder HANDOFF*.md files (DECISIONS D1/D3: `.agents/plans/**/HANDOFF*`
# `.md`, folder creation is the file tool's side effect, the bound is the
# .agents/plans/ prefix plus the HANDOFF*.md tail). UNCONDITIONAL arms: the
# allow verdicts are the designed red dev lands green, the deny verdicts are
# the cf-196 C02 boundary belt re-pinned (a sloppier pattern would silently
# widen the grant — `*` spans `/` in this matcher).
TICKET = ".agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning"
if edit_verdict(f"{TICKET}/HANDOFF.md") != "allow":
    errs.append(f"AD-254 C01: EFFECTIVE edit of {TICKET}/HANDOFF.md is not allow — the scoped `edit .agents/plans/**/HANDOFF*.md` allow must ride AFTER the `edit '*'` deny (last-match-wins, cf-196 D18; the cf197 t34 leg pins the position) — designed red until C01 dev lands the row")
if edit_verdict(f"{TICKET}/HANDOFF-runbook.md") != "allow":
    errs.append("AD-254 C01: EFFECTIVE edit of the topic-suffixed HANDOFF-runbook.md is not allow — the cf-140 naming precedent must stay inside the grant")
for deny_path in (f"{TICKET}/STATE.json", ".agents/notes/evil.md", "charts/other/x.md",
                  "scripts/y.sh", ".rulesync/rules/overview.md"):
    if edit_verdict(deny_path) != "deny":
        errs.append(f"AD-254 C01 boundary: EFFECTIVE edit of {deny_path!r} is not deny — only the HANDOFF*.md tail under .agents/plans/ is granted; a grant that reaches this path widened past AD-194 D2's narrow scope")
print("; ".join(errs))
sys.exit(1 if errs else 0)
PY

# The body token scanner (the C06 body tokens + the MUST-load trio + the
# pre-C15 compaction paragraph): every needle must read as the file's own
# passage, case policy per needle (the metadata key is code — exact case).
cat >"$TMP/bodytok.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
body = text
# the MUST-load skill trio (AD-478 C07: /wekan replaces /wekan-mcp; C06 Tasks: wekan-mcp + boards + opencode — the
# session API surface is now load-bearing).
for tok in ("/wekan", "/boards", "/opencode"):
    if tok not in body:
        print(f"the body never loads {tok} (the C06 MUST-load trio)"); sys.exit(1)
# the compaction paragraph (cf-140 C17 re-point: the C16 sweep has landed,
# so the pin is on the card-runner hook directly — the transitional
# state-tolerance is closed; the heading + the compact-pointer shape are
# what this pin carries).
if "## Compaction & fresh-start" not in body:
    print("the '## Compaction & fresh-start' heading is missing"); sys.exit(1)
i = body.find("## Compaction & fresh-start")
window = body[i:i + 2000]
if not re.search(r"card-runner.{0,40}hook", window, re.I | re.S) or "compact pointer" not in window:
    print("the compaction paragraph does not carry the hook shape (the repo-wide card-runner hook re-writes the summary into a compact pointer)"); sys.exit(1)
# The Spawn roster section (AD-504 C02): the thinned agent body names
# the single spawn target and cites the boards skill for the mechanics;
# the proxy/delegated/pipelineDispatcher tokens live in boards-reconcile
# now (checked separately in r1 below, not here).
if "## Spawn roster" not in body:
    print("the '## Spawn roster' section is missing"); sys.exit(1)
i = body.find("## Spawn roster")
window = body[i:i + 2000]
if "agent-coord" not in window:
    print("the Spawn roster section never names agent-coord"); sys.exit(1)
for retired in ("agent-board-coord", "agent-variant-coord", "agent-dep-coord"):
    if retired in window:
        print(f"the Spawn roster section still names {retired}"); sys.exit(1)
if "pipeline_status" not in window or "pipeline_reconcile_state" not in window:
    print("the Spawn roster section lost the never-claims pipeline_* pair"); sys.exit(1)
print("ok")
PY

# The loop-file contract (N8 family shape, re-pointed at the successor file):
# recognized-key frontmatter parse, the five decided fields, the model
# literal pinned outright (no later state flips this file — its lineage
# comment is the ruling trail), the D30 body legs, the owner-legs tokens.
cat >"$TMP/loop.py" <<'PY'
import re, sys

path = sys.argv[1]
want_runner = sys.argv[2]
text = open(path).read()
m = re.match(r"^---\r?\n(.*?)\r?\n---\r?\n?([\s\S]*)$", text, re.S)
assert m, "no YAML frontmatter block"
fields = {}
for line in m.group(1).splitlines():
    fm = re.match(r"^([A-Za-z_-]+):\s*(.*)$", line)
    if fm:
        fields[fm.group(1)] = fm.group(2).strip().strip('"')
errs = []
recognized = {"agent", "enabled", "model", "name", "schedule", "timezone"}
unknown = sorted(set(fields) - recognized)
if unknown:
    errs.append(f"frontmatter carries keys OpenChamber ignores silently: {unknown}")
for k in ("agent", "enabled", "model", "name", "schedule"):
    if k not in fields:
        errs.append(f"missing the decided field {k}")
if fields.get("name") != "card-reconcile":
    errs.append(f"name is {fields.get('name')!r}, want card-reconcile")
if fields.get("agent") != "agent-card-reconcile":
    errs.append(f"agent is {fields.get('agent')!r}, want agent-card-reconcile (the loop task runs the reconciler)")
if fields.get("schedule") != "0 * * * *":
    errs.append(f"schedule is {fields.get('schedule')!r}, want the hourly 0 * * * * (mirrors the dispatcher task's cadence)")
if fields.get("enabled") != "true":
    errs.append(f"enabled is {fields.get('enabled')!r}, want true (family precedent: the file ships ready, the OpenChamber task lands DISABLED until the owner approves the fingerprint — R3 Extra-2)")
if len(re.findall(r"^model:", m.group(1), re.M)) != 1:
    errs.append("more than one model row — the YAML would silently take the last")
# The model literal IS the contract here (unlike N8's staged state leg):
# the Q-A ruling extended radiance to the dispatch surface 2026-11-23 and
# this file is the successor surface — it moves only by a fresh owner
# ruling, and the file's comment block is the ruling trail.
if fields.get("model") != want_runner:
    errs.append(f"model is {fields.get('model')!r}, want {want_runner!r} (the owner-ruled runner; lineage in the comment block, moves only by a fresh owner ruling)")
if errs:
    print("; ".join(errs)); sys.exit(1)
body = m.group(2)
low = body.lower()
checks = [
    (("opencode api get /api/session",), "the live-reconciler lookup leg (opencode api get /api/session + the agent/metadata filter)"),
    (("pipelinedispatcher",), "the metadata.pipelineDispatcher self-mark leg (the marker KEY retained)"),
    (("api post", "prompt"), "the proxy forward: POST the same tick text to the live reconciler session"),
    (("delegated",), "the no-op delegated marker + archived exit on the forward leg"),
    (("api patch",), "the self-marker leg: patch YOUR OWN record's metadata when no live reconciler exists"),
]
for needles, label in checks:
    if all(n in low for n in needles):
        continue
    print(f"body lacks {label}")
    sys.exit(1)
if "agent-card-reconcile" not in low:
    print("the body never names the reconciler agent (the filter leg)"); sys.exit(1)
if not re.search(r"exactly one reconcile iteration", low):
    print("the body must run exactly ONE Reconcile iteration per the boards skill (C07's doctrine section — cited, never restated)"); sys.exit(1)
print("ok")
PY

# The comment-block token window (N8's win.py shape, self-contained): all
# tokens must land within N chars of the file top, case policy per call.
cat >"$TMP/win.py" <<'PY'
import sys

path, win = sys.argv[1], int(sys.argv[2])
ci = len(sys.argv) > 3 and sys.argv[3] == "--ci"
tokens = sys.argv[4:] if ci else sys.argv[3:]
text = open(path).read()
window = text[:win]
hay = window.lower() if ci else window
for tok in tokens:
    needle = tok.lower() if ci else tok
    if needle not in hay:
        print(f"token {tok!r} missing in the first {win} chars"); sys.exit(1)
print("ok")
PY

# --- r1: agent source + mirror, the grant contract (C06 AC5) ----------------
if want r1; then
  [ -f "$AG_SRC" ] || fail "r1[C06 AC5]: $AG_SRC missing — the reconciler agent is C06's new surface (designed red before dev)"
  [ -f "$AG_GEN" ] || fail "r1[C06 AC1/AC5]: generated mirror $AG_GEN missing — sources and generated land in the same rulesync generate commit"
  python3 "$TMP/contract.py" "$AG_SRC" || fail "r1[C06 AC5]: $AG_SRC violates the reconciler grant contract (reason above)"
  python3 "$TMP/contract.py" "$AG_GEN" || fail "r1[C06 AC5]: the generated mirror $AG_GEN violates the reconciler grant contract — the mirror is the runtime surface"
  python3 "$TMP/bodytok.py" "$AG_SRC" || fail "r1[C06 AC5]: $AG_SRC body contract failed (reason above)"
  python3 "$TMP/bodytok.py" "$AG_GEN" || fail "r1[C06 AC5]: the generated mirror body contract failed (reason above)"
  # The thinned body's former tokens live in boards-reconcile (AD-478
  # home move): the delegated/forward/pipelineDispatcher/exactly-one
  # legs are pinned there, source AND mirror.
  for f in ".rulesync/skills/boards-reconcile/SKILL.md" ".opencode/skills/boards-reconcile/SKILL.md"; do
    grep -qi 'forward' "$f" && grep -q 'delegated' "$f" && grep -q 'metadata.pipelineDispatcher' "$f"       && grep -qi 'exactly one reconcile iteration' "$f"       || fail "r1[AD-504 C02]: $f lost a thinned-body token (forward / delegated / metadata.pipelineDispatcher / exactly one Reconcile iteration)"
  done
  # Negative control 1: strip the question row — the verdict must fall out of
  # allow (the hard rule is the row, not the default).
  python3 - "$AG_SRC" "$TMP/no-question.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
tgt = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = tgt.get("permissions") or []
before = len(rows)
rows[:] = [r for r in rows if r.get("action") != "question"]
assert len(rows) < before, "fixture: no question row to strip (the live arm reddens first)"
tgt["permissions"] = rows
if outer is not tgt:
    fm["opencode"] = outer
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  v=$(python3 - "$TMP/no-question.md" <<'PY'
import fnmatch, re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
assert m, "fixture: no frontmatter written"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = (outer.get("permissions") or fm.get("permissions") or [])
def verdict(resource):
    out = "deny"
    for p in perms:
        if p.get("action") == "question" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out
print(verdict("*"))
PY
  )
  [ "$v" != "allow" ] || fail "r1[C06 AC5] NEGATIVE CONTROL FAILED — the question verdict stays allow with the row stripped (the hard rule is the row, not the default)"
  # Negative control 2: strip the dev-boards* grant — the board-write surface
  # must disappear (the reconciler's one MCP grant).
  python3 - "$AG_SRC" "$TMP/no-devboards.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
tgt = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = tgt.get("permissions") or []
before = len(rows)
rows[:] = [r for r in rows if r.get("action") != "dev-boards*"]
assert len(rows) < before, "fixture: no dev-boards* row to strip (the live arm reddens first)"
tgt["permissions"] = rows
if outer is not tgt:
    fm["opencode"] = outer
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  python3 "$TMP/contract.py" "$TMP/no-devboards.md" >/dev/null 2>&1 \
    && fail "r1[C06 AC5] NEGATIVE CONTROL FAILED — the dev-boards* grant-stripped copy passed the contract (the arm is decoration)"
  # cf-194 C03 pair (D60 shape). Both controls run against a fixture that already
  # satisfies the whole contract: a rejected mutant on its own proves nothing
  # about the harness (F18), so the accept side is a live positive control and
  # the reject side is a file differing from a PASSING one by exactly one row.
  # The fixture is built STRIP-THEN-INSERT: the source's own pipeline_* rows are
  # removed before the sanctioned pair is written, so it holds exactly one pair
  # whatever the tree looks like. An insert-into-live fixture holds the pair
  # twice once the rows land, and the control written to prove "a good surface is
  # accepted" becomes a permanent red whose only lawful fix is to break the
  # surface. Stripping leaks nothing: the live arms run contract.py on the real
  # source, so a stray or missing pipeline_* row there is still caught.
  #   fixture A = (source minus pipeline rows) + the sanctioned pair  -> ACCEPT
  #   fixture B = fixture A + a pipeline_claim row                    -> REJECT
  python3 - "$AG_SRC" "$TMP/pipe-pair.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "fixture: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
tgt = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = tgt.get("permissions") or []
rows[:] = [r for r in rows if not str(r.get("action", "")).startswith("pipeline_")]
anchor = [i for i, r in enumerate(rows) if r.get("action") == "dev-boards*"]
assert len(anchor) == 1, "fixture: dev-boards* anchor row not found exactly once"
for off, act in enumerate(("pipeline_reconcile_state", "pipeline_status")):
    rows.insert(anchor[0] + 1 + off, {"action": act, "resource": "*", "effect": "allow"})
held = [r["action"] for r in rows if str(r.get("action", "")).startswith("pipeline_")]
assert held == ["pipeline_reconcile_state", "pipeline_status"], f"fixture: built {held}, want exactly the one sanctioned pair — the control input must not depend on the tree's state"
tgt["permissions"] = rows
if outer is not tgt:
    fm["opencode"] = outer
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  out=$(python3 "$TMP/contract.py" "$TMP/pipe-pair.md" 2>&1) \
    || fail "r1[C03 AC5] POSITIVE CONTROL FAILED — the contract rejects the source plus the sanctioned pair (rows after dev-boards*, reconcile_state before status): $out. Dev cannot land this chunk green, so the pin is wrong, not the surface"
  python3 - "$TMP/pipe-pair.md" "$TMP/pipe-leak.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
tgt = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = tgt.get("permissions") or []
anchor = [i for i, r in enumerate(rows) if r.get("action") == "pipeline_reconcile_state"]
assert anchor, "fixture: pair fixture lost its anchor row"
rows.insert(anchor[0], {"action": "pipeline_claim", "resource": "*", "effect": "allow"})
tgt["permissions"] = rows
if outer is not tgt:
    fm["opencode"] = outer
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  out=$(python3 "$TMP/contract.py" "$TMP/pipe-leak.md" 2>&1) \
    && fail "r1[C03 AC5] NEGATIVE CONTROL FAILED — the contract accepted the pair PLUS pipeline_claim, so a claim row on the walker (the verb that breaks the ownership test) would pass this pin"
  ok "r1[C03]: the pipeline_* grant pair is pinned (presence, order, position after dev-boards* and before the shell deny) and its absence for claim/release is enforced — the pair fixture is accepted, the pair-plus-claim fixture is rejected"
  ok "r1[C06 AC1/AC5 + AD-504 C01 B1]: agent source + mirror exist and carry the reconciler grant contract (deny-all baseline, question/execute/skill allows, the single dev-boards* grant, the four C06 base API rows in order + the all-or-nothing C10 extension class — the A22 staged form, pattern-anchored + exactly one /agent* deny after both post rows with effective verdicts pinned), edit + subagent denies), the MUST-load trio, the pre-C15 compaction paragraph — and the grant controls redden"
fi

# --- r2: the loop file family shape + model literal + owner-legs tokens ----
if want r2; then
  [ -f "$LOOPR" ] || fail "r2[C06 AC4]: $LOOPR missing — the successor scheduled-task file lands in C06 (designed red before dev)"
  python3 "$TMP/loop.py" "$LOOPR" "$RUNNER" || fail "r2[C06 AC4]: $LOOPR fails its frontmatter/body contract (reason above)"
  # The owner legs a future reader needs (AC4: the task lands DISABLED until
  # the owner approves the fingerprint ONCE; the old tasks' retirement is
  # the owner's scheduler hygiene per the M7 single-scheduler invariant).
  python3 "$TMP/win.py" "$LOOPR" 1800 --ci 'loopFingerprint' 'retire' 'human-owned' \
    || fail "r2[C06 AC4/AC8]: $LOOPR's comment block does not name the owner-approval leg (loopFingerprint), the retirement leg (retire), and the human-owned scheduler law (R3 Extra-2: the file states the owner legs, never claims the schedule is live)"
  # Drift control: a copy with the delegated marker stripped must fail the
  # body contract (the exit protocol is the pin's substance).
  sed 's/delegated/FORWARD-EXIT/g' "$LOOPR" >"$TMP/loop-nodelegated.md"
  if python3 "$TMP/loop.py" "$TMP/loop-nodelegated.md" "$RUNNER" >/dev/null 2>&1; then
    fail "r2[C06 AC4] NEGATIVE CONTROL FAILED — the delegated-marker-stripped copy passed (the arm is vacuous)"
  fi
  # Teeth for the runner literal (D83): the id cf-178's D35 record retired is a
  # literal prefix of $RUNNER, so the shipped checker must be SHOWN to reject
  # it — a green run alone cannot tell a value pin from a prefix match.
  SUPERSEDED="${RUNNER%-long-context}"
  sed "s|^model: ${RUNNER}\$|model: $SUPERSEDED|" "$LOOPR" >"$TMP/loop-oldrunner.md"
  if cmp -s "$LOOPR" "$TMP/loop-oldrunner.md"; then
    fail "r2 control: the planted superseded runner row left the copy byte-identical — the mutant never fired"
  fi
  if out=$(python3 "$TMP/loop.py" "$TMP/loop-oldrunner.md" "$RUNNER" 2>&1); then
    fail "r2 control: a $LOOPR copy whose model row is the superseded id passed the shipped checker — the literal pin is vacuous (D83)"
  fi
  case "$out" in
    *"model is"*) ;;
    *) fail "r2 control: the superseded-runner copy reddened for the wrong reason ($out)" ;;
  esac
  ok "r2[C06 AC4]: $LOOPR carries the family frontmatter shape (five decided fields, no unknowns), the owner-ruled served runner literal, the D30 body legs, and the owner-legs comment tokens — the marker-stripped copy and a superseded-runner copy both redden"
fi

# --- r3: the body tokens (C06 AC4/AC8) --------------------------------------
if want r3; then
  [ -f "$LOOPR" ] || fail "r3[C06 AC4]: $LOOPR missing (designed red before dev)"
  python3 "$TMP/win.py" "$LOOPR" 4000 'metadata.pipelineDispatcher' \
    || fail "r3[C06]: $LOOPR never carries the self-mark metadata.pipelineDispatcher (exact case — the marker key is code, not prose)"
  python3 - "$LOOPR" <<'PY' || fail "r3[C06 AC4]: the body tokens failed (reason above)"
import re, sys
text = open(sys.argv[1]).read()
if not re.search(r"forward", text, re.I):
    print("no proxy-forward leg (a tick that found a live reconciler forwards its text and ends delegated + archived — the dispatcher's shape kept)"); sys.exit(1)
if "delegated" not in text:
    print("the delegated marker is missing (the no-op exit marker)"); sys.exit(1)
if not re.search(r"exactly one reconcile iteration", text, re.I):
    print("the body must run EXACTLY ONE Reconcile iteration per tick (the boards skill's Reconcile section — C07's doctrine, cited never restated)"); sys.exit(1)
print("ok")
PY
  ok "r3[C06 AC4]: the body carries the proxy-forward + delegated exit, the self-mark metadata.pipelineDispatcher, and exactly-one-Reconcile-iteration"
fi

# --- r4: the gate script's FOUR-name liveness set (C17 AC2, post-Q-B final) ---
if want r4; then
  [ -f "$GATE" ] || fail "r4[C17 AC2]: $GATE missing"
  python3 - "$GATE" <<'PY' || fail "r4[C17 AC2]: the gate's liveness set is not the four-name final set (reason above)"
import re, sys

text = open(sys.argv[1]).read()
names = re.findall(r'\.agent\s*==\s*"([^"]+)"', text)
# AD-504 C01: the liveness set is the two live names (agent-coord +
# the reconciler) plus the eight retired coord names legacy-kept
# (cf-197 C05 shape: agent-board-coord, agent-variant-coord and
# agent-dep-coord retired 2026-12-27; the other five retired
# 2026-12-19/20 by AD-386 C04 and the topology ruling).
want = {"agent-coord", "agent-card-reconcile",
        "agent-board-coord", "agent-variant-coord", "agent-dep-coord",
        "agent-board-coord-local", "agent-board-coord-pr",
        "agent-coord-local", "agent-coord-pr", "agent-local-coord"}
if len(names) != 10:
    print(f"{len(names)} name conjuncts, want exactly the ten on the single filter line (the two live names + the eight legacy-kept retired names)"); sys.exit(1)
if set(names) != want:
    print(f"liveness set is {sorted(names)}, want {sorted(want)} — a rename here silently drops a live session from the gate's count (the same-commit law)"); sys.exit(1)
print("ok")
PY
  # Fabricated-drift control (AC2): strip the reconciler leg — the arm must
  # redden (a set that passes with a member removed is vacuous).
  sed 's/ or .agent == "agent-card-reconcile"//' "$GATE" >"$TMP/gate-noreconcile.sh"
  if python3 - "$TMP/gate-noreconcile.sh" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
names = re.findall(r'\.agent\s*==\s*"([^"]+)"', text)
sys.exit(0 if len(names) == 4 and "agent-card-reconcile" in names else 1)
PY
  then fail "r4[C17 AC2] NEGATIVE CONTROL FAILED — the reconciler-leg-stripped gate copy passed (the pin is vacuous)"
  fi
  ok "r4[AD-504 C01]: the gate's liveness set is exactly the ten names (two live + eight legacy-kept), and the leg-stripped mutant reddens"
fi

# --- r5: WAKE_AGENTS parity — C17 final shape: the single wake agent ---
# Q-B (RETIRE, ruled): the dispatcher is gone, so the wake set collapses
# to the reconciler alone. The C06 three-way (plugin constant == the two
# wake loop files' agent set == gate ∩ skill) re-points to: plugin
# WAKE_AGENTS == {card-reconcile.md's agent row}, every wake agent is
# gate-counted, and the skill names the reconciler. Era-gated on the
# card-runner surface (the lease-era plugin's wake surface is retired
# with the plugin, cf-140 C15 — no pre-C15 world for this arm).
# cf-140 C21 re-scope (2026-11-26, pre-move): the read is the whole
# card-runner module set (every .ts, sorted, newline-joined) — the split
# moves the surface into leg modules; pre-move the set is {index.ts} and
# the read is identical to the old single-file read. The claim is
# unchanged: WAKE_AGENTS (wherever the C15 re-home lands it in the set)
# must equal the loop file's single agent.
if want r5; then
  if [ ! -f "$CR_PLUGIN" ]; then
    skip "r5: card-runner plugin absent (pre-C15) — the wake contract re-homed with the plugin; this arm engages from the card-runner surface"
  else
    [ -f "$LOOPR" ] || fail "r5[cf-140 C17 AC3]: $LOOPR missing (designed red before dev)"
    { for f in "$CR_DIR"/*.ts; do cat "$f"; printf '\n'; done; } >"$TMP/r5-cr-set.ts"
    python3 - "$TMP/r5-cr-set.ts" "$LOOPR" "$GATE" "$BD_SRC" "$BD_GEN" <<'PY' || fail "r5[cf-140 C17 AC3]: the WAKE_AGENTS parity failed (reason above)"
import re, sys

def norm(names):
    return sorted({n.strip().lower() for n in names if n.strip()})

def agent_of(path):
    m = re.match(r"^---\r?\n(.*?)\r?\n---", open(path).read(), re.S)
    assert m, f"{path} has no frontmatter"
    for line in m.group(1).splitlines():
        fm = re.match(r"^\s*agent:\s*(\S+)", line)
        if fm:
            return fm.group(1)
    raise SystemExit(f"{path} carries no agent: field")

cr = open(sys.argv[1]).read()
m = re.search(r"WAKE_AGENTS\s*=\s*\[([^\]]*)\]", cr)
if m is None:
    print("the plugin does not export a WAKE_AGENTS list"); sys.exit(1)
s1 = norm(re.findall(r"['\"]([^'\"]+)['\"]", m.group(1)))
want = norm([agent_of(sys.argv[2])])
if s1 != want:
    print(f"WAKE_AGENTS {s1} != the wake loop file's agent set {want} — post-Q-B the wake surface is the reconciler ALONE (a second member is the retired dispatcher creeping back; a missing member is a dead wake)"); sys.exit(1)
gate_names = norm(re.findall(r'\.agent\s*==\s*"([^"]+)"', open(sys.argv[3]).read()))
missing = [n for n in s1 if n not in gate_names]
if missing:
    print(f"WAKE_AGENTS members {missing} are not gate-counted — a rename silently drops the session from the gate's liveness count (the same-commit law)"); sys.exit(1)
skill_text = open(sys.argv[4]).read() + open(sys.argv[5]).read()
if "agent-card-reconcile" not in skill_text:
    print("the boards skill never names the reconciler — the Reconcile section is the wake leg's single authority"); sys.exit(1)
print("ok")
PY
    # Fabricated-drift control: widening WAKE_AGENTS with a phantom
    # member must redden the parity (a constant that ignores its loop
    # file is vacuous). The retired-dispatcher creep is the C17-era
    # regression shape — a re-added second member reddens the same way.
    # Reads the same module-set concatenation as the live leg.
    python3 - "$TMP/r5-cr-set.ts" "$TMP/cr-phantom.ts" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(WAKE_AGENTS\s*=\s*\[)([^\]]*)(\])", text)
if m is not None:
    open(sys.argv[2], "w").write(text[:m.start(2)] + m.group(2) + ', "agent-phantom"' + text[m.end(2):])
PY
    if [ -f "$TMP/cr-phantom.ts" ]; then
      if python3 - "$TMP/cr-phantom.ts" "$LOOPR" <<'PY' >/dev/null 2>&1
import re, sys

def norm(names):
    return sorted({n.strip().lower() for n in names if n.strip()})

def agent_of(path):
    m = re.match(r"^---\r?\n(.*?)\r?\n---", open(path).read(), re.S)
    assert m, "fixture: no frontmatter"
    for line in m.group(1).splitlines():
        fm = re.match(r"^\s*agent:\s*(\S+)", line)
        if fm:
            return fm.group(1)
    raise SystemExit("fixture: no agent field")

cr = open(sys.argv[1]).read()
m = re.search(r"WAKE_AGENTS\s*=\s*\[([^\]]*)\]", cr)
if m is None:
    sys.exit(1)
s1 = norm(re.findall(r"['\"]([^'\"]+)['\"]", m.group(1)))
want = norm([agent_of(sys.argv[2])])
sys.exit(0 if s1 == want else 1)
PY
      then fail "r5[cf-140 C17 AC3] NEGATIVE CONTROL FAILED — the WAKE_AGENTS + phantom-member copy passed the parity (the arm is vacuous)"
      fi
    fi
    ok "r5[cf-140 C17 AC3]: WAKE_AGENTS is the single wake agent (the reconciler — Q-B collapse), gate-counted and skill-named; the phantom-member mutant reddens"
  fi
fi

# --- r6: the card-runner roster includes the reconciler (C06 AC8) ----------
# cf-140 C21 re-scope (2026-11-26, pre-move): the read is the whole
# card-runner module set (every .ts, sorted, newline-joined) — the split
# moves the surface into leg modules; pre-move the set is {index.ts} and
# the read is identical to the old single-file read. The claim is
# unchanged: the exported BOARD_COORD_AGENTS list (wherever it lands in
# the set) must name agent-card-reconcile.
if want r6; then
  [ -f "$CR" ] || fail "r6[C06]: $CR missing — the C04 card-runner surface is the roster home (designed red before C04/C06 dev)"
  { for f in "$CR_DIR"/*.ts; do cat "$f"; printf '\n'; done; } >"$TMP/r6-cr-set.ts"
  python3 - "$TMP/r6-cr-set.ts" <<'PY' || fail "r6[C06]: the BOARD_COORD_AGENTS roster pin failed (reason above)"
import re, sys

src = open(sys.argv[1]).read()
m = re.search(r"BOARD_COORD_AGENTS\s*=\s*\[([^\]]*)\]", src)
if m is None:
    print("the card-runner source does not export a BOARD_COORD_AGENTS list"); sys.exit(1)
names = re.findall(r"['\"]([^'\"]+)['\"]", m.group(1))
if "agent-card-reconcile" not in names:
    print(f"roster is {names} — agent-card-reconcile is missing (the reconciler's own first prompt may ride the block; its tick IS board-decision context, and the hook mark suppresses repeats)"); sys.exit(1)
print("ok")
PY
  ok "r6[C06]: the card-runner injection roster includes agent-card-reconcile"
fi


# --- r7 (AD-504 C02 AC6): reconciler permission block unchanged ---------------
# C02 touches only the reconciler's spawn-roster body. The arm pins
# that the source and the generated mirror carry the SAME ordered
# permission list (nested vs flat frontmatter normalised), the
# pipeline_* pair is exactly {pipeline_reconcile_state, pipeline_status}
# in order, and claim/release stay absent — the never-claims law read
# from the rows. (The git diff frontmatter hash is the pre-chunk
# proof; this arm proves the block never drifted from its mirror.)
if want r7; then
  python3 - ".rulesync/subagents/agent-card-reconcile.md" ".opencode/agents/agent-card-reconcile.md" <<'PY' || fail "r7[AD-504 C02 AC6]: the reconciler permission block drifted (source != mirror, pipeline_* pair moved, or claim/release appeared)"
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf-8").read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    rows = (outer.get("permissions") or fm.get("permissions") or [])
    return [(str(r.get("action", "")), str(r.get("resource", "")), str(r.get("effect", ""))) for r in rows]
src, gen = perms(sys.argv[1]), perms(sys.argv[2])
if src != gen:
    print(f"permission lists differ: source {len(src)} rows vs mirror {len(gen)} rows"); sys.exit(1)
pipe = [(a, r, e) for a, r, e in src if a.startswith("pipeline_")]
if pipe != [("pipeline_reconcile_state", "*", "allow"), ("pipeline_status", "*", "allow")]:
    print(f"pipeline_* rows are {pipe}, want exactly the reconcile pair in order"); sys.exit(1)
if any(a in ("pipeline_claim", "pipeline_release") for a, _, _ in src):
    print("a claim/release row appeared on the reconciler (never-claims law broken)"); sys.exit(1)
PY
  ok "r7[AD-504 C02 AC6]: reconciler permission block identical source+mirror, pipeline_* pair exactly {reconcile_state, status}, claim/release absent"
fi

# --- r8: AD-504 C01 — the Finished archive sweep (single home: boards-reconcile) -
if want r8; then
  python3 - ".rulesync/skills/boards-reconcile/SKILL.md" ".opencode/skills/boards-reconcile/SKILL.md" ".rulesync/skills/boards-intake/SKILL.md" <<'PY' || fail "r8[AD-504 C01 T4/T5/T6]: the Finished archive sweep pin is broken (reason above)"
import sys
src, gen, intake = (open(p, encoding="utf-8").read() for p in sys.argv[1:4])
errs = []
tokens = ("**The Finished archive sweep (AD-504 C01)", "every hourly tick", "preload_board",
          '`swimlane_titles: ["In Process"]`', "get_card", "modified_at",
          "`now − modified_at >= 7 days`", "first `Pipeline:` label", "label_ids", "Other",
          "list_swimlanes", "list_lists", "create_swimlane(board_id, \"Finished\")",
          "create_list(board_id, <title>, swimlane_id=<Finished swimlane id>)",
          "tools/list", "never fall back to an In Process list", "`move_card` only",
          "to_swimlane_id", "finished=<scanned>/<aged>/<moved>/<skipped>")
for tok in tokens:
    if tok not in src or tok not in gen:
        errs.append(f"boards-reconcile sweep lacks (source or mirror): {tok!r}")
if "finished=<scanned>/<aged>/<moved>/<skipped>" in intake or ">= 7 days" in intake:
    errs.append("boards-intake restates the sweep algorithm — the algorithm is single-authored in boards-reconcile; intake cites only")
if "Finished archive sweep (on request only)" not in intake or "only on an explicit user request" not in intake:
    errs.append("boards-intake lacks the on-request-only sweep duty citing boards-reconcile")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  ok "r8[AD-504 C01 T4/T5/T6]: boards-reconcile carries the Finished archive sweep (every-tick cadence, preload + per-candidate get_card read path, lazy Finished destination resolution by swimlane+list title, age >= 7 days from modified_at only, first-exact-Pipeline: mapping with Other fallback, move_card-only bounds + Q4 create_swimlane/create_list self-heal, finished= counter); boards-intake carries only the on-request cite"
fi

printf 'card-reconcile surface: %d checks passed\n' "$checks"

[ "$FAILED" -eq 0 ] || exit 1
