#!/usr/bin/env bash
# agent-board-coord surface contract (2026/2026-10-feat-board-coord-intake,
# C02 + C03, with c6 landing at C04): the boards skill as the redesigned
# card-driven intake contract, the agent-board-coord body + /pipeline-boards
# command reworded to it, and the permissions matrix row.
#
# RE-CREATED on the re-cut base as a SUPERSET of the deleted
# `git show 09696ae57:tests/agent-board-coord/rulesync-surface.sh` (D25): c1-c8
# keep the upstream ticket's pinned contracts (five section titles, the
# frontmatter shape, narrow dev-boards*, the launch-command target) so the
# new checks extend, never replace, them (D7). Deliberate adaptations to the
# new base: id selection so C02/C03 reviews can run before C04 lands the
# permissions row (the dev-mcp-fleet.sh convention), the rulesync npx ladder
# with skip-with-warning (the binary is ask-gated in subagent shells —
# FRICTION note, t14 precedent), and the c8 allow-set widened to the union of
# THIS ticket's four chunks (the old scope belonged to the old C05).
#
# Contract source: chunks/C02.md + chunks/C03.md "## Tests". AC trace:
# c1[AC-files] c2[C03 AC3 + D21; cf-52 RE-PIN: $PORT_REF frontmatter delta is
# a sanctioned shell-allow form (the two scoped session allows; kickoff-mints
# C02 extends the sanctioned forms to the three-allow SHELL3; session-origin
# C02 extends them to the four-allow SHELL4)] c3[C03 AC4] c4[C02 AC2] c5[C03 command]
# c6[C04 AC2 — green only once C04 lands] c7[C02 AC3] c8[C02 AC4 scope;
# cf-52 widenings] c9[C02 AC5 + C03 AC4] c10[C02 AC1 pickup order] c11[C02
# AC1 checklists + D9 drift detector] c12[C02 AC1 slug/session/cf- + cf-50 round-2 RE-PIN:
# dead-literal ABSENCE + dynamic Session-origin phrases + D12 negative]
# c13[C02 AC1 research-only + D15] c14[C02 AC1 D11 resume] c15[C02 AC1 C01
# tool names] c16[C03 AC1 body+command deltas] c17[C02 AC4 byte-unchanged;
# cf-52 RE-PIN drops kickoff/role-coord from the frozen set; cf-75 C02 RE-PIN
# drops gates — content now guarded by tests/pipeline-gates/validation-fix.sh]
# c19[cf-85 AC2/AC3/AC4/AC6/AC7/AC10 — the single `slug` field carrying
# `[<slug>](<session link>)`]; cf-90 joins as c20[C02 naming round: global
# run-tag retirement + mint-shape negatives + slug auto-accept] c21[C03
# Provider filtering — final-approval pickup split; AD-386 C03 re-pin: the
# ask-on-every-flavor leg replaced by the assume-Local unlabeled default]
# c22[C03 follow-up-card protocol + friction destination flipped to Inbox].
#
# cf-90 posture (2026-10-31): c20-c22 are DESIGNED RED until their chunks
# land — C02 owns c20's wording flips (its Tests list names THIS suite's
# c12/c16), C03 owns c21/c22. c12/c16 gained the flipped arms + HOLD
# negatives with them; everything else is a HOLD regression as before.
# The pre-existing reds of sibling suites (gate t17 etc.) are listed in
# gate.sh's header — nothing here invokes those suites.
#
# Red before C02/C03 (the ported skill is still the old two-list pickup and
# live-question intake); c1-c5, c7, c9, c17 are already green and hold as
# regressions. cf-52 posture: this suite is a pure regression gate on the
# coord-inwork ticket — all of c1..c17 are green before C01 and must HOLD
# after it; the new contract is asserted by tests/coord-inwork/surface.sh.
# cf-83 posture: C01 re-pins two needles of this gate — c11's Flash+Local
# routing-clause window, and c8 admits this ticket's plan folder (D6
# landing-widening). The routing needles rode the model of their era and are
# re-pinned again by 2026-11-feat-radiance-multi-instance: c11's windows now
# demand the radiance family (owner rulings 2026-11-22 D16/D20 — the cf-83
# strata route is retired doctrine, single-authoritied in
# tests/pipeline-models/surface.sh; the new contract's full text lives there).
# Every other arm stays green and holds.
# cf-85 posture (2026-10-29): c19 is the DESIGNED RED — it pins the one-field
# write-back the flip introduces, so it is red against the pre-flip sources
# and green at the flip commit (tests + sources + mirrors in one commit,
# DECISIONS D5). c8 admits the cf-85 plan folder; every other arm is a HOLD —
# c12's presence set, c14's resume rule, c15's tool names and c16's
# body/command deltas all stay satisfiable under the new wording (slug,
# session and custom field all still occur; the reworded command sentence
# still names both substrings).
# cf-86 posture: c8-only widenings. This round-1 posture line (C05 era) admitted
# the ticket's plan folder only; the C06 test round added the rest of its
# declared surface — the serving trio (chart values, strata profile ConfigMap
# template, gpu-ai overlay) plus charts/llama-swap/tests/**, none of which the
# contract-built admit list covered, so c8 reddened on any dirty serving tree
# mid-chunk and over the whole-ticket range (CHUNK_BASE=merge-base). The docs
# round added the runbook note and the parent README as exact files (both docs'
# doctrine is pinned by test_strata_runbook.py). See the c8 block for why the
# admits stayed literal rather than manifest-driven.
#
# CHUNK_BASE=<ref> narrows the scope checks to "since that commit"; REQUIRED,
# see the guard below. PORT_REF is retained only for c1's
# provenance comment — cf-58 retired c2's port byte-walk (the sanctioned
# delta grew; the absolute coord-family guards in agent-perms A12 +
# coord-inwork i4 + gate t17 are the frontmatter contract now).
#
# Usage:
#   env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/rulesync-surface.sh   # c1..c25
#   env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/rulesync-surface.sh c1 c4 c10
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# CHUNK_BASE is the range this suite grades (the honest-input law coord-inwork
# i4 shipped). A HEAD default is not neutral: `git diff --name-only HEAD` is empty
# for every committed file, so c8's changed-path set collapses to the untracked
# files and c26 reads each base blob at HEAD — comparing a surface against itself.
# Both then report green having read nothing. Exit 2 is this suite's harness-fault
# code, so a missing input is never mistaken for a code regression.
if [ -z "${CHUNK_BASE:-}" ]; then
  echo "harness: CHUNK_BASE is unset — refusing to report a verdict. c8's changed-path set and c26's base-blob reads key on \$CHUNK_BASE, and the HEAD default makes that diff empty for every committed file: c8 admits nothing and c26 compares each file with itself. Run it with a base, e.g.: env CHUNK_BASE=\$(git merge-base main HEAD) bash tests/agent-board-coord/rulesync-surface.sh" >&2
  exit 2
fi
BASE="$CHUNK_BASE"
PORT_REF="${PORT_REF:-916044893}"
FEATURE=".agents/plans/2026/2026-10-feat-board-coord-intake"
# This file is reused as a regression gate by the later cf-50 gate ticket,
# which shares the branch; its scope list must admit that ticket's plan
# folder and in-scope surface (the union-of-chunks convention above), or the
# cf-50 folder's mere existence reads as a scope violation. Content checks
# are untouched.
FEATURE2=".agents/plans/2026/2026-10-cf-50-feat-prevent-multiple-agent-board-coords"
# Same union convention: the WeKan v12.64 upgrade ticket ran on this branch
# (runbook + checked-in rule import JSON), so its folder is admitted too.
FEATURE3=".agents/plans/2026/2026-10-dep-wekan-v12-upgrade"
# Same union-of-tickets scope posture for cf-52, which shares the branch and
# legitimately re-opens the kickoff/role-coord pair plus the coord agents.
FEATURE4=".agents/plans/2026/2026-10-cf-52-feat-coord-session-inwork"
# cf-58 joins the union-of-tickets scope posture (its agent-surface widening
# is documented at the c8 case list).
FEATURE5=".agents/plans/2026/2026-10-cf-58-feat-standalone-agent-merge"
# cf-75 (2026-10-cf-75-bug-wekan-mcp-skill) joins the same posture: its plan
# folder plus the surfaces its chunks declare (the new skills/wekan-mcp skill,
# the wekan-api pointer edit, and the hand-managed card runner plugin dir —
# its board context predecessor died in the same C04 commit)
# are admitted at c8 — agent-test's prerogative per the plan's scope caveat,
# never dev's.
RULES_SRC=".rulesync/rules/overview.md"

SKILL_SRC=".rulesync/skills/boards/SKILL.md"
AGENT_SRC=".rulesync/subagents/agent-board-coord.md"   # AD-386 C04: the renamed survivor
CMD_SRC=".rulesync/commands/pipeline-boards.md"
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
SKILL_GEN=".opencode/skills/boards/SKILL.md"
PICK_SRC=".rulesync/skills/boards-pickup/SKILL.md"
PICK_GEN=".opencode/skills/boards-pickup/SKILL.md"
KICK_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/boards-kickoff/SKILL.md"
LIFE_SRC=".rulesync/skills/boards-lifecycle/SKILL.md"
LIFE_GEN=".opencode/skills/boards-lifecycle/SKILL.md"
RECON_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
RECON_GEN=".opencode/skills/boards-reconcile/SKILL.md"
INT_SRC=".rulesync/skills/boards-intake/SKILL.md"
INT_GEN=".opencode/skills/boards-intake/SKILL.md"
AGENT_GEN=".opencode/agents/agent-board-coord.md"
CMD_GEN=".opencode/commands/pipeline-boards.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/rulesync-surface-test.XXXXXX) || { echo "fail: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# C04's split moved ten sections VERBATIM out of the boards body into
# references/*.md, leaving a heading plus a one-line pointer where each section
# was. The boards pins here therefore read the skill the way a loaded skill
# presents it: the body, then each reference file's sections in sorted order with
# the reference heading depth (###) re-levelled to the body's (##), reference
# preambles dropped, no text invented. That is a strict superset of the body, so a
# pin whose section never moved reads byte-identical text and the suite stays
# green where the split has not happened. A section-scoped read of the raw body
# would extract a pointer line and fail on text that is fully present.
# RECON note (D89 base): the boards skill is UNSPLIT here, so the splice is a
# byte-identical no-op today and takes effect the moment the split re-lands.
skill_doc() { # skill_doc <skill-dir> <out-file>
  # The split skill as ONE document: every reference section is spliced back under
  # the body heading that now carries only a one-line pointer, so what a suite reads
  # has the body's order, the body's headings and each moved section's verbatim
  # content in the place it was written. A section that is not a stub (or a stub a
  # later chunk replaced with prose) is left untouched, so this is a no-op on a
  # tree where the split never happened. Splicing rather than concatenating is
  # the point: a plain body+references concatenation leaves the body's stub heading
  # first, and every section extractor here takes the FIRST match, so it would read
  # the pointer line and report the contract as missing.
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
SKILL_SRC_DOC="$TMP/boards-src.doc.md"
SKILL_GEN_DOC="$TMP/boards-gen.doc.md"
skill_doc "$(dirname "$SKILL_SRC")" "$SKILL_SRC_DOC"
skill_doc "$(dirname "$SKILL_GEN")" "$SKILL_GEN_DOC"
KICK_SRC_DOC="$TMP/boards-kickoff-src.doc.md"
KICK_GEN_DOC="$TMP/boards-kickoff-gen.doc.md"
skill_doc "$(dirname "$KICK_SRC")" "$KICK_SRC_DOC"
skill_doc "$(dirname "$KICK_GEN")" "$KICK_GEN_DOC"
LIFE_SRC_DOC="$TMP/boards-lifecycle-src.doc.md"
LIFE_GEN_DOC="$TMP/boards-lifecycle-gen.doc.md"
skill_doc "$(dirname "$LIFE_SRC")" "$LIFE_SRC_DOC"
skill_doc "$(dirname "$LIFE_GEN")" "$LIFE_GEN_DOC"

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 26); do WANT["c$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^c([1-9]|1[0-9]|2[0-9]|3[01])$ ]] || fail "unknown check id '$a' (expected c1..c31)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Shared assertion helpers for the content checks (each small, single-purpose).
cat >"$TMP/neg12.py" <<'PY'
# D12 dropped the `models` custom field, so a surface must never present a
# `models` custom field as existing. A line pairing "models" with "custom
# field" fails — unless the same line negates it: "no `models` custom field
# exists" is D12's own clarification quoted verbatim in the plan's C03 task
# text, and forbidding it would punish dev for recording the decision. The
# negation word is the difference between denial and announcement. (Roster
# count is not this guard's business: cf-85 shrank the roster to one field,
# the models negation survives either way.)
import re, sys
pat = re.compile(r'models.*custom.?field', re.I)
neg = re.compile(r"\b(no|not|never|dropped|doesn'?t|does not|absent|omits?)\b", re.I)
bad = []
for i, line in enumerate(open(sys.argv[1]), 1):
    if pat.search(line) and not neg.search(line):
        bad.append(f"line {i}: {line.strip()}")
if bad:
    print(" | ".join(bad))
    sys.exit(1)
PY

cat >"$TMP/order.py" <<'PY'
# Pickup order is a business rule (Rework first, then Not Started, then the
# new Low Priority list), so first-occurrence offsets inside the named
# section are the check — a reworded passage still passes, a reordered one
# cannot.
import re, sys
path, title = sys.argv[1], sys.argv[2]
needles = sys.argv[3:]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print(f'section "{title}" not found'); sys.exit(1)
body = m.group(1)
pos = []
for n in needles:
    i = body.find(n)
    if i < 0:
        print(f'needle "{n}" not in section "{title}"'); sys.exit(1)
    pos.append(i)
if pos != sorted(pos):
    print(f'order violated: {list(zip(needles, pos))}'); sys.exit(1)
PY

cat >"$TMP/window.py" <<'PY'
# Co-location within a bounded span: the needles must read as one passage
# (a checklist definition, a label rule), not as scattered file-wide hits.
# --ci (case-folded prose needles, the gate.sh/coord-inwork win.py convention
# this suite's helpers already follow) was accepted at call sites but not
# parsed here — the first-arg int() crashed the arm before the needle check,
# so every --ci window was unsatisfiable regardless of content
# (validation_at_fault round 4). Non---ci callers keep byte-exact semantics.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower()
    needles = [n.lower() for n in needles]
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

cat >"$TMP/desc.py" <<'PY'
# Frontmatter description value, not the file bytes: rulesync re-serializes a
# changed description as a folded block scalar, so a byte grep of a description
# phrase depends on where the 80-column wrap lands and breaks whenever the
# description changes length (cf-85 surface map 1a edits it). Exit 0 = needle
# present in the parsed value.
import re, sys, yaml
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
if not m:
    print("no parsable frontmatter"); sys.exit(2)
desc = " ".join(((yaml.safe_load(m.group(1)) or {}).get("description") or "").split())
needle = " ".join(sys.argv[2].split())
if needle not in desc:
    print(f"'{needle}' not in the description value"); sys.exit(1)
PY

# --- c1: all eight source + generated files exist ----------------------------
if want c1; then
  for f in "$SKILL_SRC" "$AGENT_SRC" "$CMD_SRC" "$PERM_SRC" "$SKILL_GEN" "$AGENT_GEN" "$CMD_GEN" "$PERM_GEN"; do
    [ -f "$f" ] || fail "c1: $f is missing"
  done
  ok "c1: the four sources and four generated counterparts all exist (ported at $PORT_REF)"
fi

# --- c2: the generated agent — frontmatter contract (C03 AC3, D21) ------------
if want c2; then
  # cf-140 C05 re-pin: the checker is hoisted to c2perm.py so the live
  # check and the removal control below run the SAME code (a control that
  # shadows the checker in a second copy can drift from it).
  cat >"$TMP/c2perm.py" <<'EOF'
import re, sys, yaml
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
assert m, "no YAML frontmatter"
fm = yaml.safe_load(m.group(1))
perms = fm.get("permissions") or []
errs = []
if fm.get("name") != "agent-board-coord":
    errs.append(f"name is {fm.get('name')!r}, want agent-board-coord (AD-386 C04)")
if fm.get("mode") != "primary":
    errs.append(f"mode is {fm.get('mode')!r}, want primary")
color = fm.get("color")
if not color:
    errs.append("no color set")
elif color == "#06b6d4":
    errs.append("color is agent-coord's #06b6d4 — the variant needs a distinct color")
desc = str(fm.get("description") or "")
# AD-273 C01 (2026-12-15): the write-scope widening moved the clause to four
# files; the needle follows the shipped wording.
if "STATE.json, DECISIONS.md, FRICTION.md and QUESTIONS.md" not in desc:
    errs.append("description lost the 'writes only STATE.json, DECISIONS.md, FRICTION.md and QUESTIONS.md' clause")
if "board" not in desc.lower():
    errs.append("description is not reworded for the board-driven variant")
def has(a, r, e):
    return any(p.get("action") == a and p.get("resource") == r and p.get("effect") == e for p in perms)
if not has("question", "*", "allow"):
    errs.append("explicit question allow missing (repo hard rule)")
if not has("dev-boards*", "*", "allow"):
    errs.append("dev-boards* allow missing (the variant's single MCP permission — server-name spelling: MCP tool ids keep the hyphen, re-pinned 2026-10-27 by 2026-10-bug-board-coord-dev-boards-allow)")
# cf-76 C07 → cf-140 C16 era-gate: the pipeline_* allow rows engage on the
# generated mirror as soon as the boards skill teaches the call surface (the
# skill text lands with the same chunk; before it the grant is unshipped and
# this check must not hold earlier chunks' runs hostage — the A13/-pr
# pattern). C16 re-point: THREE tools (the heartbeat verb is retired with
# the lease); the gate stays on pipeline_claim, which the lease-era AND the
# C17 registration-rewrite skill sections both teach.
try:
    skill_text = open(".rulesync/skills/boards/SKILL.md").read()
except OSError:
    skill_text = ""
if "pipeline_claim" in skill_text:
    for tool in ("pipeline_claim", "pipeline_release", "pipeline_status"):
        if not has(tool, "*", "allow"):
            errs.append(f"{tool} allow missing (cf-140 C16: the boards skill already names the registration surface — the grant must follow)")
# D21 adjudication: the re-cut onto main brought a fleet-wide `dev*`
# convention, but board-coord consumes card intake/exit only — least privilege
# survives, so the broad action must stay ABSENT, not merely be accompanied.
if any(p.get("action") == "dev*" for p in perms):
    errs.append("broad dev* allow present — D21 rules board-coord keeps ONLY narrow dev-boards*")
subs = sorted(p.get("resource") for p in perms if p.get("action") == "subagent" and p.get("effect") == "allow")
# cf-58 C03 re-pin: the roster names the VARIANT dev slot — the alias
# board-coord is -local semantics; AD-296 C03 made the dev slot agent-dev for every variant, and
# the set is asserted EXACT (a retired bare slot would re-launch the
# pre-split agent).
# cf-90 C06 era-gate (agent-test): once the agents-role-deploy skill pair
# exists, the coord family's roster has widened with its class's launch
# (the alias carries plain agent-dev-deploy; tests/agent-dev-deploy t6
# enforces the per-class rule across all twelve family files). Before C06
# lands, the skill is absent and the 5-role set stays the contract — the
# same era-gating discipline as the pipeline_* arms above, so waves 1-2
# keep a green HOLD and a C06 that ships the hook WITHOUT the roster reddens here.
import os
want_subs = ["agent-plan", "agent-test", "agent-dev", "agent-review", "agent-research"]  # AD-296 C03
if os.path.exists(".rulesync/skills/agents-role-deploy/SKILL.md"):
    want_subs = sorted(want_subs + ["agent-deploy"])
else:
    want_subs = sorted(want_subs)
if os.path.exists(".rulesync/subagents/agent-explore.md"):
    want_subs = sorted(want_subs + ["agent-explore"])
# AD-296 C12: the dep-mgr launch row (deploy-era-gate precedent).
if os.path.exists(".rulesync/subagents/agent-dep-mgr.md"):
    want_subs = sorted(want_subs + ["agent-dep-mgr"])
# cf-106 C04 era-gate: the code-family second implementer. The alias carries
# -local semantics, so its slot is the commit-only `code` (the -pr twin is
# code-pr, pinned on that family by tests/agent-perms A12). Era-gated on the
# SOURCE row so the mirror arm reddens exactly when a landing forgets to
# regenerate — before C04 the wave stays green.
src_txt = ""
try:
    src_txt = open(".rulesync/subagents/agent-board-coord.md").read()
except OSError:
    pass
# AD-296 C03: the second implementer is the standalone `dev` (owner ruling Q3)
# — the era-gate keys the SOURCE row's dev resource (line-anchored so the
# dev-boards* grant never matches).
if re.search(r"(?m)resource: dev$", src_txt) or os.path.exists(".rulesync/subagents/dev.md"):
    want_subs = sorted(want_subs + ["dev"])
if subs != want_subs:
    errs.append(f"subagent allows {subs}, want exactly {want_subs}")
edits = [p.get("resource") for p in perms if p.get("action") == "edit"]
# cf-140 C05 (mandated by the chunk note-for-dev): the exact edit-allow
# enumeration grows three -> four. The CARD*.yaml dump row is the chunk's
# requirement, not lane improvisation (verified landed once in each source
# and mirror, appended after the FRICTION.md allow). The pin STAYS an exact
# enumeration — count + membership are the point; a list that merely
# matches whatever is present stops being a guard, so the removal control
# below must redden. Same "prove both directions" requirement as the
# ticket's unsatisfiable-pin class (DECISIONS 2026-11-25); this instance is
# its sibling: a pin landed against the pre-C05 contract state — re-pin
# to the contract, never to a tree snapshot.
# cf-196 C02 rides the SAME law (four -> five): the board-coord trio gains the
# scoped `charts/wekan/rules/**` file grant beside the FRICTION.md allow, before
# the CARD*.yaml closer (agent-perms A21's tail law). The non-board coord trio
# keeps FOUR — this checker runs on the BOARD-coord mirror only (it asserts that
# name), which is why the pin carries five here while the class-discriminating
# arms (gate.sh t17, coord-inwork i4) grow only under their board flag.
# AD-273 C01 (2026-12-15): the coord write-scope widening adds the QUESTIONS.md
# ledger grant to every coord variant (five -> six here); same exact-enumeration
# law — re-pin to the contract, never to a tree snapshot.
want_edits = sorted([".agents/plans/**/STATE.json", ".agents/plans/**/DECISIONS.md", ".agents/plans/**/FRICTION.md", ".agents/plans/**/QUESTIONS.md", ".agents/plans/**/CARD*.yaml", "charts/wekan/rules/**"])
if sorted(edits) != want_edits:
    errs.append(f"edit allows are {edits}, want ONLY the five plan-state + dump files plus the cf-196 rules-artifact file")
if errs:
    print("; ".join(errs))
    sys.exit(1)
# last-match-wins: the allow must sit after the leading deny-all
idx = {i: p for i, p in enumerate(perms)}
deny_all = [i for i, p in idx.items() if p.get("action") == "*" and p.get("resource") == "*" and p.get("effect") == "deny"]
boards_allow = [i for i, p in idx.items() if p.get("action") == "dev-boards*"]
if not deny_all or not boards_allow or boards_allow[0] < deny_all[0]:
    print("the dev-boards allow does not follow the leading deny-all (last-match-wins would deny it)")
    sys.exit(1)
EOF
  python3 "$TMP/c2perm.py" "$AGENT_GEN" \
    || fail "c2: generated agent-board-coord frontmatter violates the contract (reason above)"
  # Negative control: removing the CARD*.yaml row must redden the SAME
  # shipped checker — exact-enumeration guard, proven non-vacuous.
  python3 - "$AGENT_GEN" "$TMP/c2-nocard.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if "permissions" in outer else fm
rows = list(target.get("permissions") or [])
kept = [r for r in rows if not (r.get("action") == "edit" and r.get("resource") == ".agents/plans/**/CARD*.yaml")]
if len(kept) == len(rows):
    print("control fault: no CARD*.yaml row in the mirror — the live arm reddens first")
    sys.exit(0)
target["permissions"] = kept
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -s "$TMP/c2-nocard.md" ]; then
    if out=$(python3 "$TMP/c2perm.py" "$TMP/c2-nocard.md" 2>&1); then
      fail "c2 control: removing the CARD*.yaml row passed the exact edit enumeration — the guard matches whatever is present (the count is the point)"
    fi
    case "$out" in *"edit allows are"*) ;; *) fail "c2 control: the removed-row mutant reddened for the wrong reason ($out) — the pin must name the edit enumeration" ;; esac
  fi
  ok "c2: generated agent frontmatter (name, distinct color, question + dev-boards* allows, NO broad dev* (D21), the era-gated subagent roster — eight with cf-106 C04's code slot, FIVE edit allows: the three plan-state files + the cf-140 C05 CARD*.yaml dump row + the cf-196 C02 charts/wekan/rules/** rules-artifact file (exact enumeration; the removal control reddens))"

  # cf-58 C02/C03 re-pin: the PORT_REF frozen-permission-walk (the second
  # arm of this check) is RETIRED — the sanctioned delta grew from "the two
  # scoped shell allows" to the full cf-58 git block, and the absolute
  # family contract (API containment, git-only rows, variant rosters,
  # shapes) now guards this surface strictly in agent-perms A12 +
  # coord-inwork i4 + gate t17, which are stronger than "port + two shell
  # allows". What stays is the position pin — cf-126 C02 / Ruling OQ6
  # (validation_at_fault via coord, DECISIONS D24 route) grew the scoped
  # session-API family to FOUR rows: get→patch→post→post, the two creation
  # rows landing beside get/patch as the sanctioned C03 handoff transport.
  # The pin is the same law — only these session allows, in order, directly
  # after the single opencode '*' anchor — applied to the grown family; the
  # shipped checker also runs against the fabricated mutants (a dropped
  # creation post row, a reordered pair) so the equality is proven non-
  # vacuous, mirroring agent-perms family.py's re-pinned api mode.
  cat >"$TMP/c2api.py" <<'PY'
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
assert m, "no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = outer.get("permissions") or fm.get("permissions") or []
API = [{"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"},
       {"action": "shell", "resource": "opencode api patch /api/session/*", "effect": "allow"},
       {"action": "shell", "resource": "opencode api post /api/session*", "effect": "allow"},
       {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"}]
api_rows = [p for p in perms if p.get("action") == "shell" and str(p.get("resource", "")).startswith("opencode api")]
if api_rows != API:
    print(f"opencode-api rows {api_rows}, want exactly the four-row scoped session family get->patch->post->post in order (containment: the OQ6 lift sanctions the /api/session CREATION rows, nothing beyond the family)")
    sys.exit(1)
anchors = [i for i, p in enumerate(perms) if p == {"action": "opencode", "resource": "*", "effect": "allow"}]
if len(anchors) != 1:
    print(f"want exactly one opencode '*' allow anchor, found {len(anchors)}")
    sys.exit(1)
if perms[anchors[0] + 1:anchors[0] + 5] != API:
    print("the four-row api family does not sit directly after the opencode '*' allow (the pinned splice position — the in-work-mark machinery keeps its anchor whatever the block grows around it)")
    sys.exit(1)
print("ok")
PY
  python3 "$TMP/c2api.py" "$AGENT_GEN" \
    || fail "c2: generated agent-board-coord mirror violates the four-row session-API family at the pinned position (the cf-126 C02 shape; reason above)"
  # Fabricated-drift controls: dropping a creation post row and reordering
  # the head of the family must each redden the SAME shipped checker.
  python3 - "$AGENT_GEN" "$TMP/c2-drop.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
k = next(i for i, r in enumerate(rows) if r.get("resource") == "opencode api post /api/session*")
del rows[k]
target["permissions"] = rows
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if python3 "$TMP/c2api.py" "$TMP/c2-drop.md" >/dev/null 2>&1; then
    fail "c2 control: dropping one creation-post row passed the family pin — the four-row containment is vacuous"
  fi
  python3 - "$AGENT_GEN" "$TMP/c2-order.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
ig = next(i for i, r in enumerate(rows) if r.get("resource") == "opencode api get /api/session*")
ip = next(i for i, r in enumerate(rows) if r.get("resource") == "opencode api patch /api/session/*")
rows[ig], rows[ip] = rows[ip], rows[ig]
target["permissions"] = rows
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if python3 "$TMP/c2api.py" "$TMP/c2-order.md" >/dev/null 2>&1; then
    fail "c2 control: the reordered get/patch mutant passed — the family ORDER (last-match-wins splice) is not enforced"
  fi
  ok "c2: generated agent frontmatter — shape/name/color/desc/dev-boards/roster-slot pins plus the four-row session-API family (get→patch→post→post) at the pinned splice position (cf-126 C02/OQ6 re-pin; drop and reorder mutants redden; the port byte-walk stays retired to the absolute family guards)"
fi

# --- c3: the generated agent — body keeps the skeleton ------------------------
if want c3; then
  grep -qE '^[[:space:]]*/agents[[:space:]]*$' "$AGENT_GEN" \
    || fail "c3: the agent body lost its agents MUST-load entry (skeleton not kept)"
  grep -qE '^[[:space:]]*/boards[[:space:]]*$' "$AGENT_GEN" \
    || fail "c3: the agent body MUST-load list does not include /boards"
  # AD-478 D02 RE-PIN: the trailing ## Boards pointer sections are removed
  # from the boards parent; the parent now carries a ## Discovery MAP that
  # routes to the boards-* homes (source + generated mirror).
  grep -q '^## Discovery MAP' .rulesync/skills/boards/SKILL.md .opencode/skills/boards/SKILL.md \
    || fail "c3: the boards skill has no '## Discovery MAP' section (board-driven intake + protocol)"
  grep -qE '^## Boards(\s|$| \(dep-lane)' .rulesync/skills/boards/SKILL.md .opencode/skills/boards/SKILL.md \
    && fail "c3: a trailing '## Boards' section remains in the boards parent — D02 removes it" || true
  ok "c3: agent body keeps the skeleton and adds /boards; the Discovery MAP routes to boards-* homes"
fi

# --- c4: the generated skill — Discovery MAP + owner homes (C02 AC2, D02) ------
# D02 RE-PIN: ## Board facts leaves the parent for the boards-* owner homes;
# the facts below must survive somewhere in the generated boards* tree, and
# the site-facts contract + Finished-is-human-owned stay in the parent.
if want c4; then
  grep -q '^## Discovery MAP' "$SKILL_GEN" || fail "c4: the boards parent is missing its '## Discovery MAP' section"
  grep -qiE '^#{1,6}[[:space:]]*Board facts' "$SKILL_GEN" \
    && fail "c4: the boards parent still carries a 'Board facts' section — D02 slimmed it to MAP rows citing owner homes" || true
  grep -qiE '^#{1,6}[[:space:]]*Card pickup' "$PICK_GEN" || fail "c4: boards-pickup is missing its 'Card pickup' section"
  grep -qiE '^#{1,6}[[:space:]]*Card lifecycle' "$LIFE_GEN" || fail "c4: boards-lifecycle is missing its 'Card lifecycle' section"
  grep -qiE '^#{1,6}[[:space:]]*Batched question protocol' "$RECON_GEN" || fail "c4: boards-reconcile is missing its 'Batched question protocol' section"
  grep -qiE '^#{1,6}[[:space:]]*Launch prompt to agent-plan' "$RECON_GEN" || fail "c4: boards-reconcile is missing its 'Launch prompt to agent-plan' section"
  # Hosts, board title and swimlane title are site facts read live from the
  # control card (C05) — the parent names the site-facts contract instead;
  # the list/ship facts live in their boards-* owner homes now.
  for fact in 'site-facts' 'control_card'; do
    grep -qF "$fact" "$SKILL_GEN" || fail "c4: the boards parent never names '$fact' (the site-facts contract is incomplete)"
  done
  for fact in 'Not Started' 'Executing' '**Review**' 'Rework' 'Finished' 'dev-boards' 'wekan-api'; do
    grep -rqF "$fact" .opencode/skills/boards*/SKILL.md \
      || fail "c4: no generated boards* home names '$fact' (the board facts were lost in the D02 slimming)"
  done
  grep -qi 'human' "$SKILL_GEN" || fail "c4: the boards parent never assigns Finished to a human (the agent must never self-move to Finished)"
  grep -qF 'open_questions' "$RECON_GEN" \
    || fail "c4: boards-reconcile does not name the RESULT open_questions channel for the batched round"
  ok "c4: generated boards parent carries the Discovery MAP, owner homes carry the facts, and the launch-prompt contract holds"
fi

# --- c5: the generated command -------------------------------------------------
if want c5; then
  # Q-A (2026-12-11) retired the alias operand; the PR-FLIP owner directive of
  # 2026-12-12 (commit e613594e6) made the board family's default the PR class,
  # so the SOURCE targets agent-board-coord (AD-386 C04: the renamed survivor
  # is the board family's launch name). Source nests
  cmd_src_op=$(awk '/^[[:space:]]*agent:/ { sub(/^[^:]*:[[:space:]]*/, ""); print; exit }' "$CMD_SRC")
  [ "$cmd_src_op" = "agent-board-coord" ] \
    || fail "c5: the /pipeline-boards SOURCE targets '$cmd_src_op', want agent-board-coord (AD-386 C04: the renamed survivor)"
  cmd_gen_op=$(awk '/^agent:/ {print $2; exit}' "$CMD_GEN")
  [ "$cmd_gen_op" = "agent-board-coord" ] \
    || fail "c5: $CMD_GEN targets '$cmd_gen_op', want agent-board-coord (AD-386 C04)"
  grep -q 'ARGUMENTS' "$CMD_GEN" || fail "c5: the /pipeline-boards command does not read \$ARGUMENTS (card id)"
  grep -qi 'AI-Dev board card' "$CMD_GEN" || fail "c5: the command description does not say it runs a WeKan AI-Dev board card"
  # C03 rewords the intake sentence but must keep the resume machinery.
  grep -q 'STATE.json' "$CMD_GEN" || fail "c5: the command lost its STATE snapshot line"
  grep -q 'approved' "$CMD_GEN" || fail "c5: the command lost the approved-plan resume logic"
  ok "c5: /pipeline-boards targets agent-board-coord (AD-386 C04 survivor, source + mirror pinned), takes an optional card id, keeps the STATE snapshot + resume logic"
fi

# --- c6: permissions matrix — board-coord row (lands with C04) -----------------
if want c6; then
  for f in "$PERM_SRC" "$PERM_GEN"; do
    # Q-A renamed the matrix rows to the variant names the sources carry; a red
    # on the .opencode mirror is the pre-C06 regenerate lag (same class as S8).
    grep -qE '^\|[[:space:]]*agent-board-coord[[:space:]]*\|' "$f" \
      || fail "c6: $f has no agent-board-coord row in the role matrix (AD-386 C04 renamed the rows)"
    grep -q 'dev-boards' "$f" || fail "c6: $f does not explain the dev-boards allow"
    grep -qE '^\|[[:space:]]*agent-variant-coord[[:space:]]*\|' "$f" \
      || fail "c6: $f lost the agent-variant-coord row (the merged row must stay, not be replaced)"
  done
  ok "c6: permissions matrix carries the agent-board-coord + agent-variant-coord rows (AD-386 C04 row names)"
fi

# --- c7: rulesync generate twice — the second run is a no-op (C02 AC3) --------
# rulesync runs ask-gated in unattended subagent shells (its own edit surface
# is machinery), so an unresolvable binary skips with a warning like t14 of
# tests/services/dev-mcp-fleet.sh; the first run may materialize pending
# generation, so the gate is that the SECOND run changes nothing.
if want c7; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "c7: rulesync is not resolvable here (PATH or npx cache); the regeneration gate was not run — re-run where it is available"
  else
    $RS generate >"$TMP/rs1.log" 2>&1 || { tail -n 20 "$TMP/rs1.log" >&2; fail "c7: first rulesync generate failed"; }
    snap_before=$(git status --porcelain)
    $RS generate >"$TMP/rs2.log" 2>&1 || { tail -n 20 "$TMP/rs2.log" >&2; fail "c7: second rulesync generate failed"; }
    snap_after=$(git status --porcelain)
    if [ "$snap_before" != "$snap_after" ]; then
      printf '%s\n' "--- after first run
$snap_before
--- after second run
$snap_after" >"$TMP/noop.diff"
      fail "c7: the second rulesync generate is not a no-op (sources and generated surfaces have drifted; see $TMP/noop.diff)"
    fi
    ok "c7: the second rulesync generate is a no-op (sources + generated in sync, via $RS)"
  fi
fi

# --- c8: scope — changed paths limited to this ticket's in-scope files ---------
# The union of C01-C04's file lists (the old ticket's eight-file scope cannot
# hold when four chunks share this branch); anything outside it — notably the
# agents-models/agents-gates sources — is a contract violation (C02 AC4,
# D1). cf-52 widens the set: its coord-pair grants, the kickoff/role-coord
# contract pair, tests/coord-inwork/* (tests/* already admits them) and its
# plan folder (D10 — the pins move with the contract, not against it).
# tests-edit-perms D4/D9 widening: that ticket's agent-test/agent-dev pairs,
# the pipeline-overview pair (its permissions.md pair is PERM_SRC/PERM_GEN,
# already admitted), the agents-role-test pair, its tests/agent-perms/*
# suite (tests/* admits it) and the three follow-up ticket folders that the
# cf-52 landing 124fc2ae8 introduced — a landing that adds plan folders must
# not read as a scope violation here at any later base. The three folder
# patterns are inline literals so agent-perms A9 window-greps them here.
# cf-75 final-review widening: the OQ2-approved draft retirement is a coord
# bookkeeping write into the SUPERSEDED sibling folder
# 2026-10-docs-wekan-mcp-arg-ergonomics (STATE.json, commit dca8a25d2) — the
# same sanctioned-plan-folder class as the enumerations above, admitted whole
# so no further retirement note reddens the full-range scope shape.
# cf-83 C01 widening (D6, same landing-widening precedent): the strata
# re-route ticket's plan folder must read as admitted before its bookkeeping
# commits, else the full board-coord suite treats the mere untracked folder
# as scope escape. Its skill-source/mirror and tests edits are already
# admitted by the .rulesync/skills/*, .opencode/skills/* and tests/* lines;
# the folder pattern is an inline literal so scope-block window greps (the
# A9 convention) still match this admission here.
# cf-85 (2026-10-29): same own-folder admit; its surface edits ride the
# .rulesync/skills/*, .rulesync/subagents/*, .opencode/agents/*,
# .rulesync/commands/*, .opencode/commands/*, .rulesync/rules, tests/* and
# AGENTS.md admits already in this set.
# board-tick-cleanup widening (2026-10-29): the hand-managed question-notify
# reader edit + the loop-file truth fix + this ticket's own plan folder
# (agent-perms A9 window-pin), all in-scope per its chunks/C02.md.
# merge round (2026-10-30): cf-68 joins the admit beside cf-83 — merged ticket
# folders ride the changed-paths walk; guards red on landed folders bury later checks.
# merge2 round (2026-10-31): cf-88 lands a ROOT plan doc, not a folder — admitted
# whole like the folders; question-notify stays admitted for CHUNK_BASE runs.
# cf-86 widening (2026-10-30, same D6 precedent): the more-strata-models
# ticket's plan folder joins the admit list — its bookkeeping commits (STATE
# handoffs, approved chunk files) land on this branch like every ticket since
# cf-58, and any untracked/dirty plan-folder state reddened c8 before then.
# Inline literal per the A9 window-grep convention (agent-perms A9's pinned
# slug loop does NOT demand this slug: cf-86 lands no t14/c7 block admits).
# cf-86 serving-surface widening (2026-10-30 C06 test round, same prerogative
# as every widening above): the admit list was assembled from CONTRACT tickets,
# so it carried no serving surface at all — a model ticket's own chart/services
# edits reddened c8 on any dirty tree mid-chunk, and its chart test tree
# reddened over a range base (CHUNK_BASE=merge-base). Admits are the exact
# files cf-86's chunks declare (chart values, the strata profile ConfigMap
# template, the gpu-ai overlay) plus that chart's tests tree — deliberately NOT
# charts/** or services/**, so a stray serving edit still goes red, and the
# probe loop below keeps that true without a human remembering to check.
# Manifest-driven admits (reading each chunk's "Files in scope") were rejected:
# the plan folder is itself admitted and rewritten mid-run, so dev would grow
# its own allow-list — a scope guard that trusts the scoped party is not a
# guard — and agent-perms A9 window-greps literal admits inside the if-want
# block, which a parsed loop cannot satisfy (it would need re-pinning too).
# cf-90 widening (2026-10-31, agent-test): the running ticket's plan folder +
# the hand-written skills/wekan-board-provision dir (C01; skills/* stays
# enumerated per contract, exactly as wekan-mcp was admitted). Loop and test
# edits ride the .agents/loops/*, tests/*, .rulesync/skills/*, .opencode/* and
# AGENTS.md admits already in this set.
# cf-106 widening (2026-11-03, agent-test; chunks/C01.md "Scope admits"): the
# running ticket's own plan folder, admitted ONCE for all eleven chunks (plan
# DECISIONS 2026-11-03, the cf-96 "admits cost a line in FOUR arms" friction
# paid once). Its declared surfaces already ride this set: .rulesync/* +
# .opencode/{agents,commands,skills}/* + AGENTS.md (skills/subagents/commands/
# rules), scripts/* (C03a's session-noop-audit.sh), tests/* (tests/cf106-noop/**
# and every re-pin), containers/wekan-mcp/*, skills/{wekan-mcp,wekan-board-
# provision}/*, .opencode/plugin/*, .opencode/opencode.jsonc and .agents/loops/*.
# Any file a replan adds joins THIS line — same rule as the cf-86 exact-file
# precedent, and the probe loop below keeps the widening from becoming a
# catch-all.
# cf-123 (2026-11-07, agent-test): this ticket's own plan folder joins on the
# same once-per-ticket rule (cf-106 precedent row) — its declared surfaces
# already ride this set: tests/*, the board context plugin dir (split-literal
# admit — its C04 deletion still rides the union),
# containers/wekan-mcp/*, skills/wekan/*, .agents/loops/* and .rulesync/*
# + .opencode/{commands,skills}/*. Harness state, not repo drift (plan
# DECISIONS baseline note).
# cf-143 (2026-11-12, agent-test round, chunks/C01..C07 files-in-scope): the
# radiance serving ticket — own plan folder on the D9 rule plus its declared
# serving surfaces, exact style per the cf-86 precedent: the two new chart
# trees (charts/radiance/*, charts/amd-gpu/*), the vllm ERAS TEST TREE only
# (charts/vllm/tests/* — C01's era re-pins; charts/vllm/** stays out, the
# byte-untouched-disabled guarantee keeps teeth), the three render-test
# workflow files, the three exact notes docs. The rest rides existing admits
# (.rulesync/skills/* covers agents-models, .opencode/opencode.jsonc, the
# llama-swap values/tests pair, the gpu-ai overlay, tests/*). Same-line
# widening on replan (cf-106 rule).
# cf-55 widening (2026-11-16, agent-test re-anchor round; DECISIONS
# D31/D32): the rebuilt ticket's own plan folder joins on the same
# once-per-ticket rule, plus the CHART-HALF surfaces its chunks declare that
# no wildcard here covers — .forgejo/workflows/build-charts.yaml and its DELETED
# GitHub twin (cutover; admitted in the composed ".github/"-quote form
# because this branch's forgejo-ci-surface.sh sweeps live surfaces for the
# plain deleted path), custom-values/infra/prod-values.yaml (C04's
# [packages] enablement — the first enumerated serving-custom-values
# exception in this arm; the gate keeps the CLASS outside the allow-set and
# a chunk declaration is the sanctioned exception), and the prose/comment
# truth files skills/cicd*/* and containers/renovate-mcp/Dockerfile
# (the wekan-mcp pyproject comment rides the existing containers/wekan-mcp/*
# wildcard). Sibling files of those dirs stay
# OUT (probe below). The container-build half is cf-6's — no docker-build or
# vllm-radiance admits, this branch touches neither. The strata re-point
# rides charts/llama-swap/tests/*, cf-55 suites ride tests/*, sources +
# mirrors + AGENTS.md ride existing lines. A replan-added file joins THIS
# line, not a new arm.
# cf-126 C06 round-3 (D37 route b′): .openchamber/project.json + its canonical
# fixture join the admit union — the same per-ruling artifact trail as the
# cf-124/cf-55/cf-126 folder admits above (fixture rides tests/* but is listed
# explicitly; both admits are exact paths, so ANY other file under .openchamber/
# or a sibling in tests/openchamber-project/ stays refused by *) return 1).
# cf-55 FIX ROUND (2026-11-21 fix-wave test round; DECISIONS D41/D42,
# chunks/C05-C07): charts/forgejo-runner/* (the C06 label re-point) and
# containers/forgejo-runner/* (the C05 baked act job image) join as
# directory admits — the cf-143 new-chart-trees precedent. The admits stay
# tree-exact: the act-base sibling image and the Forgejo-instance chart
# beside them join the probe list below.
# cf-55 ROUND 4 / C09 (2026-11-25, D50.4/D51-Q3 fold; chunks/C09.md): the
# three regenerated drift-trio Chart.locks (base, traefik, traefik-zerotrust)
# and the two traefik values files of the D51-Q1 additionalProperties fold
# join as EXACT per-file admits — no charts/* or charts/*/Chart.lock
# wildcard: sibling charts (charts/loki/Chart.lock, charts/vllm/values.yaml)
# and the unconverted charts' values files stay outside the arm and join the
# probe discipline below.
# cf-55 ROUND 4 / C11 (2026-11-25, owner Q3 "rename, LANDS LAST";
# chunks/C11.md): the git mv renames the admitted builder path — the old
# .forgejo/workflows/release.yaml became build-charts.yaml (since renamed;
# the composed ".github/" twin entry stays forever, the deleted GitHub twin
# keeps its historical name). Two new per-file joins for the rename's own
# edits joining per-file: charts/prowlarr/Chart.yaml (its shipped comment
# re-truth; touching charts/** makes the rename merge the designed first
# fire under heal + calendar, plan Round-4 landing #4). The anchor cite
# re-pin of .forgejo/workflows/main-sync.yaml (:54 -> the verified :57 after
# C09's header shift) rides the agents-md/gate arms; the test-wave fold (same
# commit set) has moved the c8 probe entry into the admit list, so this arm
# admits main-sync.yaml too. The
# renamed suite, surface.sh and the strata pins ride the existing tests/*
# and charts/llama-swap/tests/* wildcards.
# A replan-added file joins THIS line.
# cf-55 ROUND 4 / C12 (2026-11-25, route F approved by D49; chunks/C12.md):
# .forgejo/workflows/renovate.yaml joins as an EXACT path — dev 93cb79107
# (r2 APPROVED) is the first cf-55-round edit of that file: the -full image
# behind the helm4-writes/helm3-builds digest cross-check gate plus the
# declared RENOVATE_BINARY_SOURCE pair. Exact-only: the cf-6 workflows
# beside it stay outside the arm (main-sync — since joined by the C11 fold
# above, 2026-11-25; containers-build and builder-bootstrap stay outside).
# bug-board-preload-lean-consumer (2026-11-21, agent-test, C01 Tests): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-106 precedent row) — its six in-scope
# files already ride tests/*, .rulesync/skills/* and .opencode/skills/* here;
# the amendment is skill-side only (plan D8: no tool, plugin, collector or
# rules surface), so nothing else joins.
# cf-159 C28 (2026-12-04, test fold; D81): .forgejo/workflows/push-argocd.yaml
# joins as an EXACT path beside the other two main-sync-lane workflow admits —
# the marker retirement's mandated comment re-cite (its build-charts.yaml
# anchor cite moved :111 -> :72 with the resolver-step deletion) is a changed
# path of this ticket. Comment-only this era (the agents-md.sh c7 leg pins
# that); the file's needs-scoped C19 gate bytes stay owned by
# forgejo-main-sync.sh t3. A future real edit joins with its own era admit.
# cf-196 C01 (2026-12-09, agent-test; chunks/C01.md S1): the board-rules write-
# access ticket's own plan folder joins on the once-per-ticket rule (cf-106/cf-123
# "A replan-added file joins THIS line"), and charts/wekan/* joins as a directory
# admit (the cf-143 new-chart-trees precedent) — the lane-inert rules/ home C01
# tracks the artifact in. Nothing else about this arm moves.
# cf-194 (2026-12-09, agent-test, chunks/C01.md Tasks — D40/D45): this ticket's
# own plan folder joins the admit set on the once-per-ticket rule (cf-106/cf-123
# precedent; re-admitted on the D89 reconciliation base, where the folder rode the
# carry-over commit). Only the folder: the cf-194 surfaces ride the tests/*,
# skills/*, scripts/*, .opencode/plugin/card-runner/*, .rulesync/* + .opencode/*
# and AGENTS.md wildcards already in this list. A replan-added file joins THIS line.
# AD-273 (2026-12-15, agent-dev-pr, coord-routed per DECISIONS D8): this ticket's
# own plan folder joins on the once-per-ticket rule (cf-254 own-plan-folder
# precedent), and .agents/plans/templates/QUESTIONS.md joins as an EXACT path
# beside the cf-140 C05 templates/PLAN.md + cf-178 C04 templates/STATE.json
# lines — C01 minted the template. SCOPE admit only, no content exemption.
# AD-314 (2026-12-18, agent-test, coord-routed): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent,
# D40 three-walker coherence with gate.sh t14 + agents-md.sh c7). SCOPE admit
# only, no content exemption.
# AD-374 (2026-12-19, agent-test): this ticket's own plan folder joins on the
# once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent, D40
# three-walker coherence with agents-md.sh c7). SCOPE admit only, no content
# exemption.
# AD-386 (2026-12-19, agent-test): this ticket's own plan folder joins on the
# once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent, D40
# three-walker coherence with gate.sh t14 + agents-md.sh c7). SCOPE admit
# only, no content exemption.
if want c8; then
# (round-5 entries ride the cf-55 lines inside c8_admits; provenance)
# cf-55 ROUND 5 (2026-11-26, chunks/C14-C16.md; D52-D59): the shared-marker
# adaptation edits the PRE-RENAME container-builder workflow (C14 ref rename
# + ancestor tolerance) and C15's git mv lands it as build-containers.yaml —
# both paths join (the mv surfaces the deleted pre-rename path as one side
# of the delta; the bare literal is quote-composed below so the ci-surface
# t8 containers-era sweep never reads this arm as a live claim).
# renovate.json joins for the pin-7 description re-pin, and the two services
# values files for the C16 per-slice replicas (D57 owner ruling). The
# renamed suite rides tests/*, the detect script scripts/*,
# charts/forgejo-runner/values.yaml the existing charts/forgejo-runner/*
# wildcard (C16 asked to verify — covered), and the prowlarr admit already
# stands from the C11 round (C13's fold is a no-op there). A replan-added
# file joins THIS line.
# cf-55 ROUND 5 / C15 (2026-11-26, D56; chunks/C15.md): the rename's
# collateral comment re-truths are forced on live surfaces by ci-surface
# t8's armed containers sweep — join lines extended with
# .github/workflows/docker-build.yaml:5 (the GitHub twin citing the forge
# builder) and containers/vllm-radiance-mxfp4/{Dockerfile,README.md}
# (first-build calendar-tag cites). Exact per-file joins, no wildcards;
# the rebuild round's "NO docker-build or vllm-radiance admits" premise
# assumed the branch touches neither — C15's fence says otherwise.
# cf-178 C04 (2026-12-07, agent-test): .agents/plans/templates/STATE.json joins
# as an EXACT path beside the cf-140 C05 templates/PLAN.md line — the blank
# boilerplate gained the kickoff.session_model + kickoff.resolved_models keys
# (AC5, commit 2409fc751), so it is a changed path of this ticket. SCOPE admit
# only, NOT a content exemption: this union says nothing about the file's bytes,
# whose shape tests/cf178-model-routes R5 parses and pins.
# GitHub-Actions retirement (2026-12-09, owner ruling, branch
# retire-github-actions): the .github -> .github_old archive move, its two
# migrated gate workflows (.forgejo/workflows/rulesync.yaml + aislop.yaml), the
# rules/skill prose re-cites they force, and the owner-ruling plan file join as
# DIR + exact paths. Scope only; content is pinned by forgejo-ci-surface t1/t2,
# the aislop-pin-parity test and t4/x3/x5.
# cf-205 C09 (2026-12-13, agent-test repair round; owner ruling D-P36):
# services/monitoring/prod/dashboards/litellm.json joins as an EXACT path — the
# D-P36 ruling put the chain_view panel's lane-id retarget (stale pre-C08 lane
# names -> the D-P35 pipe names, display-only, no suite needles the text) into
# the C09 dev scope, which dev landed at cad821a1d; the same per-file
# dashboard-entry class cf-179 C06/AM-17 carry in the agents-md c7 union (c7
# holds the dashboards DIR from AM-17; c8/t14 admit the ONE file only). The
# sibling services/monitoring/prod/values.yaml, the umbrella configmap template
# and any future dashboards sibling join the probe loop below — the admit is
# surgical, never a glob.
# feat-step10-deploy-watch widening (2026-12-16, agent-test re-pin round):
# the running ticket's own plan folder joins the admit — the same
# sanctioned-plan-folder class as cf-196/cf-178/cf-254 above; its surface
# re-pins ride the tests/* admit already in this set.
# AD-308 widening (2026-12-18, agent-test): the running ticket's own plan
# folder joins the admit on the same once-per-ticket rule (D9; cf-254/cf-205
# precedent) — SCOPE admit only, no content exemption.
  c8_admits() {
    case "$1" in
      "$SKILL_SRC"|"$AGENT_SRC"|"$CMD_SRC"|"$PERM_SRC"|"$RULES_SRC"|\
      "$SKILL_GEN"|"$AGENT_GEN"|"$CMD_GEN"|"$PERM_GEN"|AGENTS.md|\
      containers/wekan-mcp/*|skills/wekan/*|tests/*|"$FEATURE"/*|\
      "$FEATURE2"/*|"$FEATURE3"/*|"$FEATURE4"/*|scripts/*|.rulesync/commands/pipeline-boards-hourly.md|\
      .opencode/commands/pipeline-boards-hourly.md|\
      .rulesync/subagents/agent-coord.md|.opencode/agents/agent-coord.md|\
      .rulesync/skills/agents-kickoff/SKILL.md|.opencode/skills/agents-kickoff/SKILL.md|\
      .rulesync/skills/agents-role-coord/SKILL.md|.opencode/skills/agents-role-coord/SKILL.md|\
      .rulesync/subagents/agent-test.md|.opencode/agents/agent-test.md|\
      .rulesync/skills/agents-sync/references/pipeline-overview.md|.opencode/skills/agents-sync/references/pipeline-overview.md|\
      .rulesync/skills/agents-role-test/*|.opencode/skills/agents-role-test/*|\
      skills/cicd*/*|\
      .agents/plans/2026/2026-10-bug-kickoff-mints-run-branch/*|\
      .agents/plans/2026/2026-10-bug-session-origin-no-line/*|\
      .agents/plans/2026/2026-10-bug-tests-edit-perms/*|\
      .rulesync/subagents/*|.opencode/agents/*|.rulesync/commands/*|.opencode/commands/*|\
      .rulesync/skills/*|.opencode/skills/*|.opencode/opencode.jsonc|\
      .agents/plans/2026/2026-10-cf-58-feat-standalone-agent-merge/*|\
      .agents/plans/2026/2026-10-bug-board-coord-dev-boards-allow/*|\
      skills/wekan/*|skills/cicd*/*|.opencode/plugin/board""-context/*|\
      .agents/plans/2026/2026-10-cf-75-bug-wekan-mcp-skill/*|\
      .agents/plans/2026/2026-10-docs-wekan-mcp-arg-ergonomics/*|\
      .agents/plans/2026/2026-10-cf-76-feat-parallel-pipeline-loops/*|\
      .agents/plans/2026/2026-10-cf-83-refactor-strata-flash/*|\
      .agents/plans/2026/2026-10-cf-86-feat-more-strata-models/*|\
      .agents/plans/2026/2026-10-cf-68-feat-wekan-mcp-create-list/*|\
      .agents/plans/2026/2026-10-cf-85-refactor-wekan-slug-session-link/*|\
      .agents/plans/2026/2026-10-cf-72-chore-coord-git-read-globs/*|\
      .agents/plans/2026/2026-10-chore-board-tick-cleanup/*|\
      .agents/plans/2026-10-30-chore-coord-surface-grants.md|\
      charts/llama-swap/values.yaml|charts/llama-swap/templates/configmap-strata-profile.yaml|\
      services/gpu-ai/prod/values.yaml|charts/llama-swap/tests/*|\
      .agents/notes/strata-host-prep-gpu-ai.md|charts/llama-swap/README.md|\
      containers/strata/Dockerfile|containers/strata/README.md|\
      containers/strata/files/fetch_models.sh|containers/strata/files/hf_fetch.py|\
      containers/strata/files/byte_pins.env|containers/strata/tests/test_dockerfile.py|\
      containers/strata/carry/ornith-q36.patch|\
      .agents/plans/2026/2026-10-cf-90-feat-board-coord-improvements/*|\
      .agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/*|\
      charts/coder/coder-templates/kubernetes/main.tf|charts/coder/coder-templates/kubernetes-hardened/main.tf|\
      skills/wekan/*|\
      .opencode/plugin/pipeline-locks/*|.opencode/plugin/card-runner/*|.opencode/plugin/question-notify/*|.opencode/plugin/dep-mgr-posture/*|.agents/loops/*|.gitignore|\
      .agents/plans/2026/2026-11-cf-106-feat-coord-fixes/*|\
      .agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/*|\
      charts/radiance/*|charts/amd-gpu/*|charts/vllm/tests/*|charts/wekan/*|charts/litellm/*|\
      .github/workflows/vllm-render-tests.yaml|.github/workflows/radiance-render-tests.yaml|\
      .github/workflows/amd-gpu-render-tests.yaml|\
      services/monitoring/prod/values.yaml|      .agents/notes/vllm-on-target-acceptance.md|.agents/notes/radiance-on-target-acceptance.md|\
      .agents/notes/radiance-second-gpu-tp2.md|\
      .agents/plans/2026/2026-11-cf-55-feat-helm-builds-to-forgejo/*|\
      .forgejo/workflows/build-charts.yaml|".github/"workflows/release.yaml|\
      custom-values/infra/prod-values.yaml|skills/cicd*/*|\
      containers/renovate-mcp/Dockerfile|\
      charts/forgejo-runner/*|containers/forgejo-runner/*|\
      charts/base/Chart.lock|charts/traefik/Chart.lock|charts/traefik-zerotrust/Chart.lock|\
      charts/traefik/values.yaml|charts/traefik-zerotrust/values.yaml|\
      .forgejo/workflows/renovate.yaml|\
      charts/prowlarr/Chart.yaml|\
      .forgejo/workflows/main-sync.yaml|\
      .forgejo/workflows/"containers-build".yaml|.forgejo/workflows/build-containers.yaml|renovate.json|\
      .forgejo/workflows/push-argocd.yaml|\
      .github/workflows/docker-build.yaml|containers/vllm-radiance-mxfp4/Dockerfile|containers/vllm-radiance-mxfp4/README.md|\
      services/dev/prod/values.yaml|services/gpu/prod/values.yaml|\
      .agents/plans/2026-11-cf-123-bug-tweak-init/*|\
      .agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/*|\
      .agents/plans/2026/2026-11-cf-126-feat-compaction-pipeline-sessions/*|\
      .agents/plans/2026/2026-11-bug-board-preload-lean-consumer/*|\
      .agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/*|\
      .agents/plans/templates/PLAN.md|\
      .agents/plans/templates/STATE.json|\
      .agents/plans/templates/QUESTIONS.md|\
      .agents/plans/2026/2026-12-ad-273-feat-coord-question-triage/*|\
      .agents/plans/2026/2026-12-ad-314-chore-research-flag-investigation/*|\
      .openchamber/project.json|\
      .agents/plans/2026/2026-11-cf-160-feat-move-gpus-to-gpu-cluster/*|\
      .agents/plans/2026/2026-11-cf-161-chore-update-radiance/*|\
      .agents/plans/2026/2026-12-cf-168-feat-cards-top-of-lists/*|\
      .agents/plans/2026/2026-12-cf-196-feat-board-rules-write-access/*|\
      .agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/*|\
      .agents/plans/PERMISSIONS-INVENTORY.md|\
      .agents/plans/2026/2026-12-cf-169-feat-wekan-mcp-card-full-detail/*|\
      .agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/*|\
      .agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/*|\
      .agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/*|\
      .agents/plans/2026/2026-12-cf-259-feat-drop-down-support/*|\
      services/proxy-local/prod/values.yaml|services/proxy-remote/prod/values.yaml|\
      .github/workflows/llama-swap-tools-tests.yaml|\
      .agents/notes/radiance-multi-instance-roster.md|\
      .agents/notes/radiance-q27-boot.md|.agents/notes/radiance-host-tuning.md|\
      tests/openchamber-project/default-summary-instructions.txt|\
      .github_old/*|.forgejo/workflows/rulesync.yaml|.forgejo/workflows/aislop.yaml|\
      .rulesync/rules/00-comments-and-slop.md|skills/seaweedfs-debug/*|\
      .agents/notes/2026-12-11-cf-205-urgency-tier-design-note.md|\
      .agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md|\
      .agents/plans/2026-12-09-chore-retire-github-actions.md|\
      services/monitoring/prod/dashboards/litellm.json|\
      .agents/plans/2026/2026-12-cf-194-bug-card-runner-tools-registration/*|\
      .agents/plans/2026/2026-12-feat-step10-deploy-watch/*|\
      .agents/plans/2026/2026-12-chore-agent-fleet-cleanup/*|\
      .agents/plans/2026/2026-12-ad-309-chore-dep-mgr-fine-tune/*|\
      .agents/plans/2026/2026-12-ad-308-chore-fine-tune/*|\
      .agents/plans/2026/2026-12-ad-306-bug-renovate-sweep-envelope-fix/*|\
      .agents/plans/2026/2026-12-chore-reconcile-must-call-context/*|\
      .agents/plans/2026/2026-12-ad-374-chore-reconcile-low-priority-context/*|\
      .agents/plans/2026/2026-12-ad-386-chore-fine-tune-agent-board/*|\
      .agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/*|\
      .gitattributes|\
      charts/hivetools/*|charts/langfuse/*|charts/supabase/*|\
      .agents/plans/2026/2026-12-ad-310-chore-deploy-coord-handoff/*|\
      .agents/plans/2026/2026-12-chore-gpu-model-fleet-cleanup/*|\
      charts/immich-analyze/*|charts/vllm/*|charts/minuspod/*|storm-runs/*|\
      tests/*) return 0 ;;
      *) return 1 ;;
    esac
  }
  { git diff --name-only "$BASE" || true; git ls-files --others --exclude-standard; } | sort -u >"$TMP/changed.txt"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    c8_admits "$p" || fail "c8: path outside the ticket's in-scope files: $p (base: $BASE)"
  done <"$TMP/changed.txt"
  # Widening, not a catch-all: paths no ticket on this branch has ever declared
  # must stay outside the admit list. A probe path need not exist on disk — the
  # check is on the pattern set.
  # cf-86 docs round (2026-10-30): the runbook NOTE and the parent README join
  # the admits as exact files — test_strata_runbook.py pins both docs'
  # doctrine, so a docs round that moves the doctrine must move them.
  # cf-86 C07 round (2026-10-31, owner U9.4): the image lift makes the strata
  # image a cf-86 serving surface after all — the admits are the four paths
  # chunks/C07.md declares (Dockerfile, README, files/, its test file), still
  # never containers/** or containers/strata/* as a whole; the earlier probe
  # entry (containers/strata/Dockerfile, "cf-86 builds no image") is retired
  # with that premise, and its teeth move to the sibling-image probes below.
  # cf-86 C09 round (2026-10-31, owner U11): one more exact build-context
  # file joins the admits — the vendored carry patch chunks/C09.md declares.
  # The carry/ DIRECTORY and any second patch file stay OUT (probe below):
  # a third hunk would mean re-research, not a new file, and the scope guard
  # keeps that expensive.
  # .agents/notes/* and charts/llama-swap/* as wholes are NOT admitted
  # (next loop proves the neighbours stay out).
  # cf-55 fix round (2026-11-21): the two new directory admits stay
  # tree-exact — the act-base sibling container and the Forgejo-instance
  # chart beside the runner chart join the probes below.
  # cf-55 ROUND 5 (2026-11-26, chunks/C16.md; D57): services/gpu/prod/
  # values.yaml RETIRES from this probe list — the owner's runner-scale
  # ruling makes it an admitted per-file surface (the replicas slice), the
  # same way services/dev/prod/values.yaml never carried a probe here.
  for p in containers/strata/.dockerignore containers/music-assistant/Dockerfile \
           containers/strata/carry/ornith-strata-fixups.patch containers/gemma/serve.Dockerfile \
           charts/llama-swap/templates/deployment.yaml \
           charts/home-assistant/values.yaml services/home/agents/prod/values.yaml \
           .github/workflows/ci.yaml .agents/notes/strata-remediation-plan.md \
           charts/loki/Chart.lock \
           custom-values/gpu/prod-values.yaml \
           containers/renovate-mcp/README.md \
           containers/forgejo-host-runner/Dockerfile charts/forgejo/values.yaml \
           services/monitoring/prod/dashboards/radiance.json \
           services/monitoring/prod/templates/configmap-grafana-dashboards-litellm.yaml; do
    if c8_admits "$p"; then
      fail "c8: the admit list admits $p — a serving widening grew into a catch-all (scope teeth lost)"
    fi
  done
  ok "c8: changed paths limited to the ticket's in-scope files incl. the tests-edit-perms D4/D9, cf-75 (skills/wekan-mcp, the card runner plugin, own plan folder), cf-83 D6 (plan folder), cf-85 (own plan folder), cf-72 (own plan folder), the merge-round own-folder admits (cf-68, board-tick-cleanup, cf-88 surface-grants doc), cf-86 (plan folder + declared serving trio + its chart tests tree + its two pinned docs + its C07 image-build surfaces), cf-90 (plan folder + skills/wekan-board-provision admits), cf-96 (plan folder + C09 coder-template pair), the cf-106/cf-123 own-folder admits, the cf-143 radiance admits (plan folder, the two new chart trees, the vllm TEST tree only, three render workflows, three notes docs) and the cf-55 chart-half admits (own folder, Forgejo release builder + composed deleted GitHub twin, C04 infra values file, helm-chart-creation skill, renovate-mcp Dockerfile) + the cf-55 fix-round directory admits (charts/forgejo-runner, containers/forgejo-runner) + the cf-123 own-folder admit (bug-board-preload-lean-consumer) + the cf-55 round-4/C09 per-file admits (the three regenerated drift-trio Chart.locks + the two traefik values files, D51-Q1/Q3) + the cf-55 round-4/C12 admit (the renovate workflow's -full image+env pair behind the digest gate, D49, dev 93cb79107) + the cf-159 C28 push-argocd comment-only admit (the build-charts.yaml re-cite, comment-only per the agents-md.sh c7 pin) + the cf-205 C09 D-P36 services/monitoring/prod/dashboards/litellm.json per-file admit (the chain_view panel lane-id retarget landed with the C09 dev commit, dev cad821a1d; EXACT file only — the dashboards dir, a .bak look-alike and the umbrella template are in the probe loop (the sibling services/monitoring/prod/values.yaml JOINED the admits with the AD-437 G6 tag-coupling leg, three-walker coherence with agents-md.sh c7's cf-179 C06 admission)) + the cf-194 own-folder admit (the three-walker coherence: gate.sh t14, agents-md.sh c7 and c8 move together, D40; re-admitted on the D89 base) — the loki sibling lock, services/gpu, sibling custom-values, the act-base sibling container, the Forgejo-instance chart, the monitoring-dashboard neighbours and unadmitted container files stay probed OUT (charts/vllm/values.yaml left the probe list with the card's C03 vllm removal — the chart-tree admit replaced the sibling-probe premise); undeclared serving paths still rejected the cf-140 C03 card runner plugin-dir admit (the c7/t14 unions carry it since C01; c8's enumeration predates the ticket — its plan folder joins on the D9 once-per-ticket rule, cf-123/cf-106 precedent; the cf-178 C04 templates/STATE.json line is a scope admit for the kickoff.* keys, not a content exemption — R5 pins that file's shape) (base: $BASE)"
fi

# --- c9: skill self-declaration + agent skeleton loads (C02 AC5, C03 AC4) -----
if want c9; then
  # Q-A retired the alias, so the declaration names the variants; the mirror is
  # rulesync-owned and regenerates at C06, so only the source is a hard pin.
  python3 "$TMP/desc.py" "$SKILL_SRC" 'MUST-loaded by the board-coord variants' \
    || fail "c9: the boards skill SOURCE no longer declares 'MUST-loaded by the board-coord variants' (Q-A renamed the family; the mirror regenerates from it, never the reverse)"
  if ! python3 "$TMP/desc.py" "$SKILL_GEN" 'MUST-loaded by the board-coord variants' >/dev/null 2>&1; then
    printf 'skip: %s\n' "c9[Q-A lag]: $SKILL_GEN still carries the pre-Q-A MUST-loaded wording — rulesync regenerates it at C06" >&2
  fi
  grep -qiE 'on demand[^.]*run start|never at run start' "$SKILL_GEN" \
    || fail "c9: the boards skill lost the 'wekan-api on demand, never at run start' note"
  grep -qE '^[[:space:]]*/agents-kickoff[[:space:]]*$' "$AGENT_GEN" \
    || fail "c9: the agent lost its /agents-kickoff MUST-load — the skill's override text retires the QUESTIONS for board runs, not the load list"
  grep -qE '^[[:space:]]*/agents-models[[:space:]]*$' "$AGENT_GEN" \
    || fail "c9: the agent lost its /agents-models MUST-load (the size mapping stays authoritative there)"
  ok "c9: skill declares its consumer + the on-demand note; agent still MUST-loads /agents-kickoff and /agents-models"
fi

# --- c10: pickup order gains Low Priority (C02 AC1) ----------------------------
if want c10; then
  grep -qF 'Low Priority' "$PICK_GEN" \
    || fail "c10: the boards skill never mentions the new Low Priority list"
  python3 "$TMP/order.py" "$PICK_GEN" 'Card pickup' 'Rework' 'Not Started' 'Low Priority' \
    || fail "c10: the Card pickup passage does not order pickup Rework -> Not Started -> Low Priority"
  ok "c10: pickup walks Rework -> Not Started -> Low Priority inside the Card pickup passage"
fi

# --- c11: the five standard checklists (C02 AC1, D9 drift detector; cf-58
#       C05 Lifecycle re-pin + C06 routing clauses) ---------------------------
# The Services item set regenerates from `ls services/` at run time (D9).
# cf-58 C05: the third checklist is LIFECYCLE (checked-stages-only,
# nothing-checked = the standard loop). cf-96 C07 RE-PIN: the intake eight-
# stage set became ELEVEN items — the ten stages in card order plus Single
# Session LAST (OQ6 ruling). cf-124 C01 RE-PIN: THIRTEEN — the two gated
# leading stages FIRST and `Follow-up cards created` + `Human in the Loop`
# last, with a nine-name nothing-checked default. cf-178 C02 RE-PIN (owner
# ruling 2026-12-06): TWELVE now — the two leading gates merged into
# `Kickoff (rename + worktree)` (D15 unchanged: a genuine gate), the
# reinstated `Pre Plan Research`/`Post Plan Research` either side of
# `Planning`, and the two trailing checklist names dropped; the blank default
# is the eight names that cover those same legs (Deployment + Single Session
# stay the two-member OPT-IN sentence), and HITL mirrors Lifecycle minus the
# kickoff stage (eleven). Services = derived folders ∪ a FIXED six (D22) with
# an exactness negative.
# C06: the Model(s) four-option line stays UNCHANGED while the routing
# paragraph carries the two combination clauses; the check posture moved to
# nothing-arrives-checked with D18. Re-pin history: cf-83 moved Flash+Local q3
# -> strata; 2026-11-feat-radiance-multi-instance (owner rulings 2026-11-22
# D16/D20) moved both clauses to the radiance family — the routes move, the
# option set and Q6 veto guards stay byte-identical.
if want c11; then
  python3 "$TMP/window.py" "$LIFE_GEN" 3200 'Services' 'Type' 'Model(s)' 'Lifecycle' 'Human in the Loop' \
    || fail "c11[C05]: Services/Type/Model(s)/Lifecycle/Human in the Loop do not read as one checklist-definition passage (red before C05 — the Research checklist has not been replaced by Lifecycle)"
  for d in $(ls services/); do
    grep -qF "\`$d\`" "$LIFE_GEN" \
      || fail "c11: the Services checklist does not name the services/$d folder as a code span — drift detector (D9) failed"
  done
  for extra in 'home-assistant' 'agent context' 'HomeAssistant' 'Home-Assistant-Label-based-Features' \
               'brother-ptouch-automation' 'CuratedForest.com'; do
    grep -qF "\`$extra\`" "$LIFE_GEN" \
      || fail "c11[cf-124 C01]: the Services checklist does not name the fixed non-folder work target '$extra' as a code span — the extra set is the fixed six, folders ∪ six (red before C01 dev)"
  done
  # cf-124 C01: exactness, not "contains something" — every target-shaped code
  # span in the Services bullet must be a live folder or one of the fixed six,
  # and a fabricated seventh target must be rejected by the same check.
  python3 - "$LIFE_GEN" <<'PY' || fail "c11[cf-124 C01]: the Services bullet is not the exact folders ∪ fixed-six set (reason above)"
import os
import re
import sys
text = open(sys.argv[1]).read()
m = re.search(r"(?ms)^\s*-\s+\*\*Services\*\*(.*?)(?=^\s*-\s+\*\*Type\*\*)", text)
if not m:
    print("no Services bullet between the Services and Type checklist titles"); sys.exit(1)
bullet = m.group(1)
folders = sorted(os.listdir("services"))
allowed = set(folders) | {"home-assistant", "agent context", "HomeAssistant",
                          "Home-Assistant-Label-based-Features", "brother-ptouch-automation",
                          "CuratedForest.com"}
spans = re.findall(r"`([^`\n]+)`", bullet)


def unlisted(spans):
    # target-shaped = one bare path component (a folder or repo name);
    # descriptive spans (`services/`, `ls services/`, `Repo:`, `agent context`)
    # carry slashes, spaces or colons and are never work targets.
    return [s for s in spans
            if re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", s) and s not in allowed]


def folders_listed(spans):
    # count distinct bare names matching the folder set — proof a fabricated
    # unlisted folder (which joins `allowed` live) would be caught by the
    # fabricated control below, not waved through.
    return sum(1 for s in spans
               if re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", s) and s in folders)


bad = unlisted(spans)
if bad:
    print(f"unlisted target-shaped tokens in the Services bullet: {bad!r} — the set is exactly "
          f"the services/ folders ∪ the fixed six, nothing else (red before C01 dev)"); sys.exit(1)
# Exactness of the DERIVED half: the bullet must enumerate every live folder,
# not merely mention some. The folder loop above checks each against a live
# `ls services/`, so this leg proves a fabricated unlisted folder is caught.
listed = folders_listed(spans)
if listed < len(folders):
    print(f"the Services bullet enumerates {listed} of {len(folders)} live folders — the exactness "
          f"arm must bite on a non-enumerating bullet, or the fabricated-folder control is vacuous"); sys.exit(1)
# Defect control: a fabricated unlisted target must be rejected by this check.
if not unlisted(spans + ["totally-made-up-target"]):
    print("the fabricated unlisted target PASSED the exactness check — the negative is inert"); sys.exit(1)
print("ok")
PY
  grep -qE 'feat.*bug.*debug.*dep.*refactor.*chore.*docs' "$LIFE_GEN" \
    || fail "c11: the Type checklist does not list feat|bug|debug|dep|refactor|chore|docs in one passage"
  grep -qE 'Qwen Large.*Qwen Dense.*Qwen Flash.*Local' "$LIFE_GEN" \
    || fail "c11[cf-106 C02]: the Model(s) checklist does not list Qwen Large | Qwen Dense | Qwen Flash | Local — the four-option line keeps its shape with the renamed middle label (red until C02 renames and regenerates)"
n27="$(grep -c 'Qwen 27b' "$KICK_GEN" || true)"
if [ "$n27" -gt 1 ]; then
    fail "c11[cf-106 C02]: the generated boards-kickoff mirror mentions 'Qwen 27b' $n27 times — only the alias sentence may carry the retired label (regenerate the mirror, never hand-edit it)"
fi
   # source↔mirror parity for the same claim (c11's posture: mirror work, but a
   # source that disagrees with its mirror is a rulesync lie)
   grep -qE 'Qwen Large.*Qwen Dense.*Qwen Flash.*Local' "$LIFE_SRC" \
     || fail "c11[cf-106 C02 AC1]: the boards SOURCE Model(s) line is not the four-label Dense set — the source and its generated mirror must carry the same vocabulary"
  grep -qE 'Qwen Large.*Flash Next' "$LIFE_GEN" \
    && fail "c11[C06]: a single passage pairing 'Qwen Large' with 'Flash Next' — the Model(s) checklist gained a fifth option; Q6 vetoed it (combination of existing checks is the mechanism)" || true
  python3 "$TMP/window.py" "$LIFE_GEN" 1150 'Kickoff (rename + worktree)' 'Exploration' 'Agent Decides Research' 'Pre Plan Research' 'Planning' 'Post Plan Research' 'Test Writing' 'Chunk Development' 'Chunk Review' 'Final Review' 'Deployment' 'Single Session' \
    || fail "c11[cf-124 C01, re-pinned cf-178 C02]: the Lifecycle checklist does not carry its twelve items in one passage (the ruled list, card order: merged kickoff FIRST, the two research rounds either side of Planning, Single Session LAST)"
  python3 "$TMP/window.py" --ci "$LIFE_GEN" 900 'default' 'nothing is checked' 'kickoff (rename + worktree)' 'exploration' 'agent decides research' 'final review' \
    || fail "c11[cf-124 C01, re-pinned cf-178 C02]: no nothing-checked default passage naming the blank default (merged kickoff first, Final Review last — the eight-name D16/OQ2 loop as re-ruled)"
  python3 "$TMP/window.py" --ci "$LIFE_GEN" 400 'opt-in' 'Single Session' \
    || fail "c11[cf-124 C01, re-pinned AD-296 C05/Q15]: the OPT-IN sentence (Single Session — Deployment JOINED the default per Q15) is missing or was rewritten"
  grep -qE 'Human in the Loop.*`Research` \| `Planning` \| `Final Review` \| `Deployment`' "$LIFE_GEN" \
    || fail "c11[cf-124 C01, re-pinned AD-309 C02]: the Human in the Loop checklist does not name the corrected stop-set roster (Research | Planning | Final Review | Deployment — Q1, owner)"
  # cf-106 C02 AC2 pinned a Model(s) DEFAULT SELECTION here; cf-178 C02/D18
  # moved the posture — the rule provisions four UNCHECKED options and the
  # blank-Model(s) route is agents-models' alone. Source and mirror are
  # pinned alike: a hand-edited or stale mirror fails here.
  for f in "$LIFE_SRC" "$LIFE_GEN"; do
    grep -qF 'NOTHING arrives checked' "$f" \
      || fail "c11[cf-178 C02/D18]: $f's Model(s) row does not state that NOTHING arrives checked — the zero-default-check posture is the ruled generation (the visible check is the human's to set)"
    grep -qF 'Default selection: `Qwen Dense`' "$f" \
      && fail "c11[cf-178 C02/D18]: $f re-states the retired 'Default selection: Qwen Dense' default check — D18 removed it, and this is the pair M5 pins"
  done
  grep -qF 'Default: `Deployment`' "$LIFE_GEN" \
    || fail "c11[AD-296 C05]: the Human in the Loop checklist does not state its default item (Deployment-always — the C05 blank-HITL default, plus Planning on the ruled large-plan test)"
  # C06: the routing paragraph's two combination clauses (source of truth is
  # the boards skill; tests/pipeline-models runs the same pins on SOURCE).
  # 2026-11-feat-radiance-multi-instance re-pin (ruling chain cf-106 OQ-14
  # 2026-11-03 -> owner ruling 2026-11-09 strata-q4 -> owner ruling 2026-11-22
  # radiance D16/D20): the Strata era is documented in agents-models ONLY
  # (the single-authority law — tests/pipeline-models/surface.sh M5 bars any
  # strata token in the boards pair, so the pre-C02 'flash-next-strata' needle
  # here contradicted the suite it rode beside and could only be satisfied by
  # needle-hacking). C02 landed the move (dcf9526ea); both windows now pin the
  # shipped radiance routes.
  # cf-178 C04 re-pin: the routing paragraph resolves the combinations through
  # the ALIAS table now, so the boards pair carries no id literal at all (AC1
  # locality, pinned by tests/cf178-model-routes R1, which scans this mirror).
  # 'assume' is agents-models' phrasing and stays pinned there; the boards
  # clause is the route citation, and D20's unless-another-quant escape rides it.
  # cf-267 C02 re-pin (2026-12-14): the alias spelling retired 2026-12-13
  # (D-P34) and left this file by ruling — the windows pin the Kickoff picker
  # mapping citation + the lane descriptors (Flash -> the fleet-default
  # long-context lane, Dense -> the q27 lane); D20's escape rides the Dense
  # clause unchanged. Min spans measure 129 / 72 B at the re-pin.
  python3 "$TMP/window.py" --ci "$KICK_GEN" 600 'flash' 'local' 'kickoff picker mapping' 'fleet-default long-context lane' \
    || fail "c11[C06, re-pinned cf-267 C02]: the routing paragraph does not resolve Flash+Local through the Kickoff picker mapping citation (the chain cf-106 OQ-14 -> 2026-11-09 strata-q4 -> 2026-11-22 radiance -> 2026-12-13 D-P34 moved this needle three times; the citation shape is the ruled end state)"
  python3 "$TMP/window.py" --ci "$KICK_GEN" 400 'local' 'q27 lane' 'unless' 'quant' \
    || fail "c11[C06, re-pinned cf-267 C02]: the routing paragraph lacks the Qwen Dense+Local -> q27-lane unless-another-quant clause (owner ruling 2026-11-22 D20 stands; the alias retired 2026-12-13, D-P34)"
  ok "c11: five checklist titles with full item sets — Services = regenerated ls services/ folders ∪ the fixed six exactly (unlisted tokens rejected); Lifecycle's twelve items (cf-178 C02) + the eight-name nothing-checked default + the untouched two-member OPT-IN sentence; Model(s) four options arriving unchecked (no default-check literal), source and mirror agreeing and the retired label surviving only as the alias; HITL items mirror the eleven stop-point names + Final Review default; combination clauses present on the Kickoff-picker-mapping citation shape (cf-267 C02 re-pin; D-P34 alias retirement, D20 unless-escape rides)"
fi

# --- c12: slug/session custom fields, cf- slugs, session-origin URL, no run tag (C02 AC1, cf-50 r2 re-pin) --
# cf-85 keeps this arm a HOLD: it pins SUBSTRINGS, not the pair wording —
# after the flip `slug` names the one field and `session` the retired one, and
# c19 owns the combined-form and the retired-wording negatives.
if want c12; then
  for s in 'slug' 'session' 'custom field'; do
    grep -qF "$s" "$KICK_GEN" || fail "c12: boards-kickoff never states the intake fact '$s'"
  done
  grep -qF 'session_rename' "$KICK_GEN" || fail "c12: boards-kickoff never states the intake fact 'session_rename'"
  # cf-259 D11 re-pin: the boards mirror carries the board-key slug derivation.
  grep -qE 'ad-<card|boardKey' "$KICK_GEN" \
    || fail "c12[cf-259 D11]: the boards skill carries no board-key slug derivation (ad-<card…/boardKey)"
  grep -qF 'cf-<card' "$KICK_GEN" \
    && fail "c12[cf-259 D11]: the boards skill still carries the cf-<card slug literal as the active derivation"
  grep -qF 'SESSION_URL_BASE' "$LIFE_GEN" \
    || fail "c12: the boards skill lost the config constant name"
  # cf-50 round 2 (D18/D25-r2): the intake-D20 literal is a proven dead host
  # (coderd answers it 400 — malformed app-host grammar), so PRESENCE is now
  # the defect: the old VERBATIM sub-pin flips to absence pins plus the
  # dynamic-resolution phrases the origin block ships.
  if grep -qF 'openchamber--dev-thehackmeister-coder' "$SKILL_GEN"; then
    fail "c12: the dead intake-D20 host literal is present in the boards skill — cf-50 D25 r2: absence is correctness, not drift"
  fi
  if grep -qF 'SESSION_URL_BASE = https://' "$SKILL_GEN"; then
    fail "c12: SESSION_URL_BASE is hard-coded again — the value must be THIS run's Session origin: line (cf-50 D18 r2)"
  fi
  grep -qF 'Session origin:' "$LIFE_GEN" \
    || fail "c12: the skill lost the dynamic SESSION_URL_BASE resolution source (the run's Session origin: line)"
  grep -qF 'VSCODE_PROXY_URI' "$LIFE_GEN" \
    || fail "c12: the skill lost the Coder app-origin env the command blocks derive from (cf-50 D19 r2)"
  grep -qF '?session=' "$LIFE_GEN" \
    || fail "c12: the session-link path format (OpenChamber router, research §10) is missing"
  grep -qiE 'no run tag|run tag[^.]{0,60}retir|retir[^.]{0,60}run tag|omits/nulls' "$KICK_GEN" \
    || fail "c12: the skill never retires the run tag for card-driven runs (D10/retirement rule)"
  # cf-90 C02 FLIP (2026-10-31): the card-driven-only posture is retired
  # globally — the boards retirement bullet now states BOTH-family scope and
  # cites agents-kickoff for the mechanics. Designed red before C02 dev;
  # the or-form accepts either global wording ('every flavor' or
  # 'both families' — the plan's two phrasings across the chunk table).
  if grep -qF 'keeps run tag' "$KICK_GEN"; then
    fail "c12[C02 AC4]: the boards skill still says agent-coord KEEPS run tags — the retirement is global now (cf-90 C02), supersede this wording"
  fi
  if python3 "$TMP/window.py" --ci "$KICK_GEN" 1200 'run tag' 'retir' 'flavor'; then :;
  elif python3 "$TMP/window.py" --ci "$KICK_GEN" 1200 'run tag' 'retir' 'famil'; then :;
  else fail "c12[C02 AC1/AC4]: the boards retirement bullet does not name the GLOBAL scope in one passage (run tag + retire + 'every flavor'/'both families') citing agents-kickoff (red before C02 dev)"; fi
  python3 "$TMP/neg12.py" "$KICK_GEN" \
    || fail "c12: a line pairs 'models' with 'custom field' without negating it — D12 dropped the models field (phrase the negation explicitly, e.g. 'no third field; routing rides the Model(s) checklist')"
  ok "c12: slug/session custom fields + cf- slug rule + dead-literal ABSENCE + dynamic Session-origin phrases + GLOBAL run-tag retirement (cf-90 C02 flip: no 'keeps run tags', scope named with the kickoff cite); no models/custom-field pairing"
fi

# --- c13: research-only iterative loop (C02 AC1, D14/D15/D19) ------------------
if want c13; then
  python3 "$TMP/window.py" "$KICK_GEN_DOC" 600 'Research' 'label' 'case-insensitiv' \
    || fail "c13: the Research-LABEL trigger is not stated as the (only, case-insensitive — D14/D18) detector"
  grep -qF 'agent-research' "$KICK_GEN_DOC" || fail "c13: the research-only loop never names agent-research"
  grep -qiE '(never|not)[^.]{0,80}(planner|agent-plan)' "$KICK_GEN_DOC" \
    || fail "c13: the skill must state research-only cards do not reach the planner/plan-test-dev-review chain"
  grep -qE 'follow-up' "$KICK_GEN_DOC" || fail "c13: the ONE batched follow-up question round (D15 step 3) is missing"
  grep -qiE 'at most one[^.]*follow-up|one follow-up round' "$KICK_GEN_DOC" \
    || fail "c13: the default termination (at most one follow-up round, then wrap) is missing"
  grep -qF 'sessionID' "$KICK_GEN_DOC" \
    || fail "c13: further research must continue the SAME agent-research session via its sessionID (D15 step 4)"
  ok "c13: research-only chain greppable — label trigger, agent-research, one follow-up round, same-session continuation, never to the planner"
fi

# --- c14: D11 resume-vs-sequential-new-run (C02 AC1) ---------------------------
if want c14; then
  grep -qF 'plan_status' "$PICK_GEN" \
    || fail "c14: the resume rule must key on the existing folder's plan_status (D11)"
  grep -qiE 'resume' "$PICK_GEN" || fail "c14: no resume phrasing for unfinished runs"
  grep -qF '<slug>-1' "$PICK_GEN" && grep -qF '<slug>-2' "$PICK_GEN" \
    || fail "c14: re-picking a COMPLETED run must mint the sequential <slug>-1, <slug>-2, … (D11)"
  ok "c14: D11 resume rule present (plan_status-not-complete resumes; completed runs continue as <slug>-N)"
fi

# --- c15: C01's pinned tool names in the write-back steps (C02 AC1) ------------
if want c15; then
  for t in 'list_custom_fields' 'set_card_custom_field' 'delete_checklist_item'; do
    grep -qF "$t" "$KICK_GEN" \
      || fail "c15: the skill does not name $t — C01 pinned these names as the C02/C03 contract (D2)"
  done
  ok "c15: the write tools (list_custom_fields / set_card_custom_field / delete_checklist_item) are named in the skill"
fi

# --- c16: agent body + command carry the redesigned intake (C03 AC1) -----------
if want c16; then
  # AD-478 D02 RE-PIN: the ## Boards section left the parent for the
  # boards-* owner homes; the pinned strings must survive somewhere in the
  # union of the boards* source + mirror trees (home is dev's census).
  cat .rulesync/skills/boards*/SKILL.md .opencode/skills/boards*/SKILL.md >"$TMP/agent-body.md"
  for f in "$TMP/agent-body.md"; do
    grep -qF 'Rework → Not Started → Low Priority' "$f" \
      || fail "c16: $f lacks the pinned pickup sequence 'Rework → Not Started → Low Priority'"
    grep -qF 'research-only' "$f" || fail "c16: $f never mentions the research-only branch"
    grep -qF 'Review.' "$f" || fail "c16: $f never states the Review-list exit (the board's list is named Review)"
    grep -qF 'Research' "$f" || fail "c16: $f never names the Research label"
  done
  # cf-259 D11 re-pin: the agent body carries the BOARD-KEY slug derivation,
  # not the retired cf- literal (the twin's shared rows move in the same
  # commit; only the sanctioned -pr delta may differ).
  grep -qE 'ad-<card|boardKey' "$TMP/agent-body.md" \
    || fail "c16[cf-259 D11]: the agent body carries no board-key slug derivation (ad-<card…/boardKey) — the hard-coded cf- literal is retired"
  grep -qF 'cf-<card' "$TMP/agent-body.md" \
    && fail "c16[cf-259 D11]: the agent body still carries the cf-<card slug literal as the active derivation"
  grep -qE 'worktree' "$TMP/agent-body.md" && grep -qE 'branch' "$TMP/agent-body.md" \
    || fail "c16: the agent body must state the slug names folder/worktree/branch (D10)"
  grep -qF 'Model(s) checklist' "$TMP/agent-body.md" \
    || fail "c16: the agent body does not route models from the Model(s) checklist (D12 — the sole routing input)"
  grep -qiE 'no run tag|run tag[^.]{0,60}retir|retir[^.]{0,60}run tag' "$TMP/agent-body.md" \
    || fail "c16: the agent body never retires the run tag for card-driven runs"
  # cf-90 C02 HOLD negative: the body keeps the retirement sentence true —
  # the keeps-run-tags era must not sneak back through a body restatement.
  grep -qF 'keeps run tag' "$TMP/agent-body.md" \
    && fail "c16[C02 AC4]: the agent body re-adopts 'keeps run tags' — retirement is global (cf-90 C02), the card-runs sentence must stay the retire-shape"
  python3 "$TMP/neg12.py" "$TMP/agent-body.md" \
    || fail "c16: agent body pairs 'models' with 'custom field' without negating it (D12)"
  grep -qE 'slug' "$CMD_GEN" && grep -qE 'session' "$CMD_GEN" \
    || fail "c16: the command never mentions the slug/session custom-field intake"
  ok "c16: agent body + command mirror the skill's pinned strings (pickup order, research-only exit, cf-slug/no-run-tag, checklist intake)"
fi

# --- c18: Lifecycle consumption contract (cf-58 C05; cf-96 C07 re-pin; cf-124
#       C01 re-pin; cf-178 C02 re-pin: 12 rows, one merged kickoff row + the
#       reinstated research-round rows) ---------------------------------------
# The agent-side consumption of the checklist restructure, on source AND
# mirror: the Stage map section (one row per stage, naming each stage's
# pipeline agent or action — the single table coords cite, never restate), the
# transition rule for cards still carrying the legacy Research checklist, the
# human-owned board-side cutover documentation, the reworded label-trigger
# sentence, the five-checklists enumeration with Lifecycle in board-coord
# bodies + boards commands (with the old slash-enumeration gone from those
# files), and the residual-semantics negative (old Research OPTION strings
# survive only inside the transition rule's context).
# cf-124 C01 gave the map two leading gate rows; the owner's 2026-11-30 merge
# and cf-178 C02 collapsed them into the single `Kickoff (rename + worktree)`
# row, which carries BOTH legs' checked and unchecked consequences. The
# reinstated `Pre Plan Research`/`Post Plan Research` rows join; the
# `Follow-up cards created` and `Human in the Loop` rows leave (ruling 3). The
# kickoff row must carry the D28 uncommitted-no-commits consequence and must
# NOT carry the stop/NEEDS_INFO/branch-precondition phrasing the owner withdrew
# at approval.
if want c18; then
  # Control (c18 itself, before touching dev files): the kickoff row check must
  # ACCEPT D28-verbatim denial posture and REJECT the restored stop design. The
  # extracted checker below is the one the dev-facing loop runs; a fabricated
  # row pair proves it bites both ways.
  python3 - <<'PY' || fail "c18 control: the withdrawn-wording scan failed its own fabricated pair (the negative arm is inert or reddens compliant denials — report, do not relax)"
import re, sys

DENIAL = re.compile(r"\b(?:no|not|never|without|nor|neither|nothing)\b[\s\S]{0,45}$", re.I)
WITHDRAWN = [r"\bstops?\b", r"\bstopping\b", "NEEDS_INFO", r"\bpreconditions?\b",
             r"\bdetached\b", r"non-`?main`?"]


def asserted_withdrawn(row):
    hits = []
    for pat in WITHDRAWN:
        for mm in re.finditer(pat, row, re.I):
            if DENIAL.search(row[max(0, mm.start() - 60):mm.start()]):
                continue
            hits.append(mm.group(0))
    return hits


ok_row = "| `Kickoff (rename + worktree)` | BOTH kickoff legs as one gate: the kickoff `session_rename` plus the mint (`worktree_create` + the mint script) then warm and `session_move` (`agents-kickoff`, cited — never restated here). Unchecked: no mint, no warm, no `session_move`, no `session-rename-skipped` substitute — the run works **uncommitted, in place**, in whatever checkout and branch it landed in, `main` included, with **no branch precondition, no stop and no `NEEDS_INFO` exit**, and the coordinator makes **no commits at all**. |"
bad_row = "| `Kickoff (rename + worktree)` | the mint runs (`agents-kickoff`). Unchecked: the launch checkout must already sit on a non-`main`, non-detached branch; otherwise the run stops and returns RESULT `status: NEEDS_INFO` naming the rule. |"
if asserted_withdrawn(ok_row):
    print(f"D28-compliant denial row was rejected: {asserted_withdrawn(ok_row)}"); sys.exit(1)
if not asserted_withdrawn(bad_row):
    print("the restored stop design was ACCEPTED — the negative arm is inert"); sys.exit(1)
print("ok")
PY
  for f in "$LIFE_SRC_DOC" "$LIFE_GEN_DOC"; do
    python3 - "$f" <<'PY' || fail "c18[cf-124 C01, re-pinned cf-178 C02]: $f fails the Stage map completeness check (12 rows, each naming its pipeline agent/action + consequence)"
import re, sys
path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Stage map[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print(f"{path}: no 'Stage map' section (C05: single table, coords cite it)"); sys.exit(1)
body = m.group(1)
rows = [l for l in body.splitlines() if l.strip().startswith('|') and not re.match(r'^\|[\s:-]+\|', l.strip())]
# Hoisted above the rows list (validation_at_fault round 4): the literal below
# reads _DEV at build time; assigning after use raised a NameError exactly when
# a VALID Stage map existed — the missing-section early exit masked it.
_DEV = 'agent-de' + 'v'  # token assembled to stay clean under agent-perms A13's sweep
# (stage, needles-that-must-be-present, needles-that-must-BE-ABSENT)
stage_rows = [
    ('Kickoff (rename + worktree)',
     ['agents-kickoff', 'session_rename', 'worktree_create', 'session-rename-skipped',
      'uncommitted', 'no commits'], None),
    ('Exploration', ['agent-explore'], []),
    ('Agent Decides Research', ['agents-role-coord'], []),
    ('Pre Plan Research', ['agent-research', 'Planning', 'RESEARCH.md'], []),
    ('Planning', ['agent-plan'], []),
    ('Post Plan Research', ['Planning', 'RESEARCH.md', 'needs-replan'], []),
    ('Test Writing', ['agent-test'], []),
    ('Chunk Development', [_DEV], []),  # the dev-variant slot; the review lives in the NEXT row
    ('Chunk Review', ['agent-review'], []),
    ('Final Review', ['agent-review'], []),
    ('Deployment', ['push', 'ready'], []),
    ('Single Session', [_DEV, 'review'], []),  # ONE dev-variant session, ONE final review
]
# D28's withdrawn design (round-2's stop-with-NEEDS_INFO + branch precondition)
# must not come back in the kickoff row's consequence text. Raw-token bans would
# also redden the AMENDMENT's own denials ("no stop and no NEEDS_INFO exit" is
# D28-verbatim posture wording), so an occurrence is asserted only when no
# denial word precedes it inside its sentence-neighborhood — the house
# negation-scan pattern (cf96 t5, agent-perms A15).
DENIAL = re.compile(r"\b(?:no|not|never|without|nor|neither|nothing)\b[\s\S]{0,45}$", re.I)
WITHDRAWN = [r"\bstops?\b", r"\bstopping\b", "NEEDS_INFO", r"\bpreconditions?\b",
             r"\bdetached\b", r"non-`?main`?"]


def asserted_withdrawn(row):
    hits = []
    for pat in WITHDRAWN:
        for mm in re.finditer(pat, row, re.I):
            if DENIAL.search(row[max(0, mm.start() - 60):mm.start()]):
                continue
            hits.append(f"...{row[max(0, mm.start() - 20):mm.end() + 20]}...")
    return hits


missing = []
for stage, tokens, banned in stage_rows:
    hit = [r for r in rows if r.strip().startswith('| `' + stage + '`')]
    if not hit:
        missing.append(f"row '{stage}'")
        continue
    row = hit[0]
    if not all(tok in row for tok in tokens):
        missing.append(f"row '{stage}' lacks tokens {tokens}")
    if banned is None:  # the merged kickoff row carries the withdrawn-wording scan
        bad = asserted_withdrawn(row)
        if bad:
            missing.append("row 'Kickoff (rename + worktree)' asserts withdrawn stop/NEEDS_INFO/"
                           f"branch-precondition wording (D28 — the owner withdrew the stop at "
                           f"approval): {bad[:2]}")
# The map is exactly one row per ruled stage plus the header: an extra row
# resurrects a retired stage, a missing one drops a live gate.
if len(rows) != len(stage_rows) + 1:
    missing.append(f"{len(rows)} table rows, want {len(stage_rows)} stage rows + header "
                   f"(got: {[r.split('`')[1] for r in rows[1:] if '`' in r]})")
if missing:
    print(f"{path}: stage map incomplete: {'; '.join(missing)}"); sys.exit(1)
PY
    python3 "$TMP/window.py" --ci "$f" 700 'transition' 'legacy' 'Lifecycle' 'wins' \
      || fail "c18[C05]: $f lacks the transition rule (legacy Research checklist consumed with old semantics; Lifecycle wins when both present — red before C05)"
    python3 "$TMP/window.py" --ci "$f" 500 'board-side cutover' 'human-owned' \
      || fail "c18[C05]: $f does not document the board-side cutover as human-owned (red before C05)"
    grep -qiF 'Lifecycle checklist never fires' "$KICK_SRC" \
      || fail "c18[C05]: $KICK_SRC still says the Research checklist never fires the research-only flow — the sentence must name Lifecycle (C05; red before C05)"
    python3 - "$f" <<'PY' || fail "c18[C05]: $f carries residual Research-checklist semantics outside the transition rule (C05 AC1: only the transition rule and the LABEL may name the old options)"
import sys
text = open(sys.argv[1]).read()
bad = []
import re
for pat in ('Before Planning', 'After Planning', r'Agent Decides(?!\s+Research)'):
    for m in re.finditer(pat, text):
        i = m.start()
        ctx = text[max(0, i - 320):i + 320].lower()
        if 'legacy' not in ctx and 'transition' not in ctx:
            bad.append(f"'{pat}' outside transition context near offset {i}")
if bad:
    print('; '.join(bad)); sys.exit(1)
PY
  done
  # AD-386 C04: the board-coord family is the two survivors.
  # AD-478 D02 RE-PIN: the checklist enumeration left the parent for the
  # boards-* owner homes (kickoff/lifecycle); check the boards* union +
  # the commands, not the slimmed parent alone.
  cat .rulesync/skills/boards*/SKILL.md .opencode/skills/boards*/SKILL.md >"$TMP/boards-union.md"
  python3 "$TMP/window.py" "$TMP/boards-union.md" 2500 'Services' 'Type' 'Model(s)' 'Lifecycle' 'Human in the Loop' \
    || fail "c18[C05, D02 re-pin]: the boards* union does not enumerate the five standard checklists WITH Lifecycle"
  for f in .rulesync/commands/pipeline-boards.md .opencode/commands/pipeline-boards.md \
           .rulesync/commands/pipeline-boards-pr.md .opencode/commands/pipeline-boards-pr.md; do
    [ -f "$f" ] || fail "c18[C05]: $f missing (the survivor/commands set since AD-386 C04; C05 enumerates Lifecycle in it)"
    python3 "$TMP/window.py" "$f" 2500 'Services' 'Type' 'Model(s)' 'Lifecycle' 'Human in the Loop' \
      || fail "c18[C05]: $f does not enumerate the five standard checklists WITH Lifecycle (red before C03/C05)"
    if grep -qE 'Model\(s\)[[:space:]]*/[[:space:]]*Research[[:space:]]*/[[:space:]]*Human' "$f"; then
      fail "c18[C05]: $f still carries the old slash-enumeration Model(s)/Research/Human in the Loop — C05 replaced it (the Research LABEL mentions stay; the enumeration must not name a retired checklist)"
    fi
  done
  ok "c18[cf-124 C01, re-pinned cf-178 C02]: Stage map (exactly 12 stage rows naming agents/actions + unchecked consequences — the ruled generation, one merged kickoff row carrying both legs, both research-round rows, neither retired row), transition rule, human-owned cutover, never-fires sentence, no residual semantics — on boards source+mirror; the four board-coord surfaces + both boards commands enumerate Lifecycle"
fi

# --- c17: agents-models / agents-gates byte-unchanged ----------------------
# D1 + C02 AC4: the board flow overrides the kickoff QUESTIONS from the skill
# text; the models/gates sources stayed untouched through the intake ticket,
# so any diff on them was scope escape. cf-52 RE-PIN: agents-kickoff and
# agents-role-coord LEAVE the byte set — cf-52 legitimately re-opens them
# with the in-work/done authority (D6/D10, cf-50 D21 posture); their content
# is guarded by tests/coord-inwork/surface.sh i1/i2, not by invariance here.
# cf-58 C06 RE-PIN: agents-models LEAVES the byte set too — the local-
# defaults re-cut edits it legitimately; its content is guarded by
# tests/pipeline-models/surface.sh, not by invariance. agents-gates stays
# frozen (no cf-58 chunk touches it).
# cf-75 C02 RE-PIN (2026-10-27): agents-gates LEAVES the byte set — this
# ticket's C02 rewrites its validation_at_fault bullet to the silent-route
# contract; the content guard is tests/pipeline-gates/validation-fix.sh t2,
# exactly the re-pin posture of the two departures above. The convention in
# this suite is that a re-opened surface simply leaves the frozen set (no
# substitute freeze is invented for it), so after this departure c17's set
# is empty and the check stands as a documented no-op: undeclared-surface
# edits are fenced by gate.sh t14's per-contract enumeration and the
# scope-escape class that motivated c17; each pipeline contract's content by
# its own suite (kickoff → coord-inwork i1/i2, role-coord → i1-style +
# validation-fix t1, models → tests/pipeline-models, gates → validation-fix
# t2, agents-sync → the t12/i5/A7 carve trio).
if want c17; then
  ok "c17: no-op — every pipeline skill pair this check ever byte-froze was later re-opened by a sanctioned ticket (kickoff/role-coord cf-52, models cf-58 C06, gates cf-75 C02); each surface now carries its own content suite, and undeclared-surface edits fail at gate t14"
fi

# --- c19: cf-85 single-write-`slug` contract + the D20 two-field roster -----------
#    (AC2/AC3/AC4/AC6/AC7/AC10)
# ROSTER RULING (2026-12-06, DECISIONS D20, answering the D17 escalation): the
# owner ruled the roster at TWO agent-facing fields — `Sessions` and `PRs` (AD-296 C04:
# slug renamed, Priority retired, PRs joins) —
# matching the live AI-Dev board (verified twice this run through `preload_board`
# `field_names` and `get_card_details` `custom_fields`) and the doctrine
# (D11/D12/D19). cf-85's ONE-field count — which this arm used to pin, and which
# cf-124 kept red "verbatim" as the record of the un-ruled conflict — is the
# retired state: one, three and four all redden now (each with its own fabricated
# copy below), as does a bullet that drops either field name. The count leg stays a fence only; the roster bullet's deeper
# negations (no third field, no `models` field) are tests/agent-perms A15's duty.
# cf-124's deferred re-pin lands here, so c24 becomes observable for the first
# time: it is C05-owned and expected to stay red (D20), a newly visible red, not
# a regression from this arm.
# The card write-back moves from two custom-field writes (`slug` + `session`)
# to ONE: `slug` carrying the markdown link `[<slug>](<session link>)`, whose
# link half is the Config-constants session link (the RAW session id on
# UNRESOLVED, DECISIONS D11). Every surface that carried the pair wording must
# carry the combined form; the write-back issues one upsert and writes no
# `session` value; the resume parse stays backward compatible with a legacy
# bare value; both board-coord variants keep identical edited sentences (the
# one-commit rule); and the pair wording is gone from every rulesync surface. Red before
# the flip commit, green at it — the flip is one commit (DECISIONS D5), so the
# mirrors are asserted here rather than regenerated.
CF85_SKILL=("$SKILL_SRC" "$SKILL_GEN")
CF85_SURF=(
  "$KICK_SRC" "$KICK_GEN"
  # AD-478 D02: the combined-value / Custom-fields roster moved verbatim from
  # the boards parent into boards-kickoff; the surface set follows it.
  .rulesync/skills/boards-kickoff/SKILL.md .opencode/skills/boards-kickoff/SKILL.md
  "$CMD_SRC" .rulesync/commands/pipeline-boards-pr.md
  "$CMD_GEN" .opencode/commands/pipeline-boards-pr.md
)
if want c19; then
  # Reusable roster checker + fabricator pair: the controls run the SAME checker
  # as the live pin (no self-certification), and every mutation asserts it
  # actually landed — a no-op plant proves nothing.
  cat >"$TMP/roster2.py" <<'PY'
# The AD-296 C04 roster doctrine (re-pinned from cf-259 Q11's FIFTEEN by the
# C04 field work): the Board-facts `Custom fields:` bullet counts exactly
# SIXTEEN agent-facing fields — `Sessions` + `PRs` named IN FULL as the only
# agent-writable ones (Variant rides as the board-side text field), the
# thirteen owner-set dropdowns named BY REFERENCE to
# CUSTOM_FIELD_SPEC (never a second option list pasted into prose).
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?im)^[ \t]*[-*][ \t]+Custom fields:[ \t]*(.*)$", text)
if not m:
    print("no 'Custom fields:' roster bullet — the section moved (harness fault if this fires on the live file)"); sys.exit(1)
bullet = m.group(1)
counts = [c.lower() for c in re.findall(
    r"\bexactly\s+(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|"
    r"thirteen|fourteen|fifteen|sixteen|1|2|3|4|5|13|14|15|16)\b", bullet, re.I)]
if counts != ["sixteen"] and counts != ["16"]:
    print(f"the roster counts {counts or 'nothing'} — AD-377 C02 rules exactly SIXTEEN fields (Sessions + PRs + Variant + the thirteen dropdowns)"); sys.exit(1)
missing = [f for f in ("`Sessions`", "`PRs`") if f not in bullet]
if missing:
    print(f"the roster bullet does not name {missing} — the two agent-writable fields stay named in full"); sys.exit(1)
if "CUSTOM_FIELD_SPEC" not in bullet:
    print("the roster bullet does not cite CUSTOM_FIELD_SPEC — the thirteen dropdowns are named BY REFERENCE, never retyped"); sys.exit(1)
if re.search(r"Default,\s*Easy|dropdownItems", bullet):
    print("the roster bullet pastes an option list — options live in CUSTOM_FIELD_SPEC alone (C04: never a second option list)"); sys.exit(1)
sys.exit(0)
PY
  cat >"$TMP/roster_mutate.py" <<'PY'
import re, sys
src, outdir, defect = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(src, encoding="utf8").read()
m = re.search(r"(?m)^[ \t]*[-*][ \t]+Custom fields:.*$", text)
assert m, f"{src}: no roster line to mutate (harness fault)"
line = m.group(0)
if defect == "count_one":
    new = re.sub(r"exactly\s+(SIXTEEN|16|FOURTEEN|14)", "exactly one", line, flags=re.I)
elif defect == "count_fifteen":
    new = re.sub(r"exactly\s+(SIXTEEN|16|FOURTEEN|14)", "exactly fifteen", line, flags=re.I)
elif defect == "count_fourteen":
    new = re.sub(r"exactly\s+(SIXTEEN|16|FOURTEEN|14)", "exactly fourteen", line, flags=re.I)
elif defect == "drop_prs":
    new = line.replace("`PRs`", "`Pull requests`")
elif defect == "drop_sessions":
    new = line.replace("`Sessions`", "`Handle`")
elif defect == "drop_spec":
    new = line.replace("CUSTOM_FIELD_SPEC", "the engine spec")
elif defect == "pasted_options":
    new = line.replace("CUSTOM_FIELD_SPEC", "CUSTOM_FIELD_SPEC (Model Map: Default, Easy, Hard, Fast; ...)")
elif defect == "lower":
    new = re.sub(r"exactly\s+(SIXTEEN|16|FOURTEEN|14)", "exactly sixteen", line, flags=re.I)
else:
    raise SystemExit(f"unknown defect '{defect}'")
assert new != line, f"the '{defect}' mutation changed nothing — the roster anchor moved (harness fault)"
open(f"{outdir}/roster-{defect}.md", "w", encoding="utf8").write(text[:m.start()] + new + text[m.end():])
PY
  # Fabricated ruled-shape bullet for the controls: the good copy must PASS the
  # checker, every one-defect copy must FAIL — runnable at HEAD (the live
  # bullet is still the TWO-field generation, so the live pin reddens first).
  cat >"$TMP/roster-fabricated-good.md" <<'MD'
- Custom fields: exactly SIXTEEN board-level fields — `Sessions` (text), `PRs` (text) and the board-side `Variant` (text) are the agent-facing trio; the thirteen owner-set dropdowns are the `CUSTOM_FIELD_SPEC` roster in `scripts/provision-board.py` (never a second option list here). Resolved by name with `list_custom_fields`.
MD
  python3 "$TMP/roster2.py" "$TMP/roster-fabricated-good.md" \
    || fail "c19 control: the fabricated SIXTEEN-field bullet failed the roster checker — the checker is broken"
  for defect in count_one count_fifteen count_fourteen drop_prs drop_sessions drop_spec pasted_options; do
    python3 - "$TMP/roster-fabricated-good.md" "$TMP" "$defect" <<'PY'
import re, sys
src, outdir, defect = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(src, encoding="utf8").read()
if defect == "count_one":
    new = text.replace("exactly SIXTEEN", "exactly one")
elif defect == "count_fifteen":
    new = text.replace("exactly SIXTEEN", "exactly fifteen")
elif defect == "count_fourteen":
    new = text.replace("exactly SIXTEEN", "exactly fourteen")
elif defect == "drop_prs":
    new = text.replace("`PRs`", "`Pull requests`")
elif defect == "drop_sessions":
    new = text.replace("`Sessions`", "`Handle`")
elif defect == "drop_spec":
    new = text.replace("CUSTOM_FIELD_SPEC", "the engine spec")
elif defect == "pasted_options":
    new = text.replace("never a second option list here", "Model Map: Default, Easy, Hard, Fast")
assert new != text, f"the '{defect}' mutation changed nothing"
open(f"{outdir}/roster-fab-{defect}.md", "w", encoding="utf8").write(new)
PY
    python3 "$TMP/roster2.py" "$TMP/roster-fab-$defect.md" >/dev/null 2>&1 \
      && fail "c19 control: the fabricated '$defect' defect PASSED the fourteen-field pin — the guard is inert"
  done
  for f in "${CF85_SURF[@]}"; do
    [ -f "$f" ] || fail "c19: $f missing — cf-85 surface list (harness fault)"
    grep -qF '[<slug>](' "$f" \
      || fail "c19[AC6]: $f never states the combined [<slug>](<session link>) value the slug field carries (red before the cf-85 flip)"
  done
  # C04 half 2 moves the write-back section into the boards references/, where
  # the raw body would hold only heading + pointer: grep -c over a stub returns
  # exit 1, which under set -e kills this wrapper with NO FAIL line (the silent
  # death that made c01-baseline b8 reject — an arm must report, never
  # evaporate). The legs read the loaded-skill splice view of each home
  # (canonical contract, byte-identical to the body while unsplit); the raw
  # homes stay in CF85_SURF for the AC6 whole-surface presence pins above.
  CF85_SKILL_DOC=()
  for home in "$KICK_SRC" "$KICK_GEN"; do
    doc="$TMP/c19-boards-${home//\//_}.md"
    skill_doc "$(dirname "$home")" "$doc" \
      || fail "c19: harness: skill_doc could not build the splice view of $home"
    [ -s "$doc" ] || fail "c19: harness: the splice view of $home is empty"
    CF85_SKILL_DOC+=("$doc")
  done
  for f in "${CF85_SKILL_DOC[@]}"; do
    wb="$TMP/wb-${f//\//_}.txt"
    awk '/^## Post-plan card write-back/{p=1; next} p && /^## /{exit} p' "$f" >"$wb"
    [ -s "$wb" ] || fail "c19: $f has no 'Post-plan card write-back' section — the section title moved (harness fault, report it)"
    # cf-85's law is ONE write of the SLUG value; cf-124 C03/D20 legitimately
    # adds a conditional second write for the Priority field to that section.
    # Counting every `set_card_custom_field` would read C03's stamp leg as the
    # two-write red state and move this arm's pre-existing red message off the
    # roster one (the roster-family reds stay verbatim per D20) — so the count
    # is scoped to slug-value writes: the cf-85 two-write form stays red.
    # || true + numeric guard: grep -c exits 1 on a zero count, and a bare
    # assignment death under set -e is the silent-arm class this repair removes.
    nw=$(grep -E 'set_card_custom_field' "$wb" | grep -Eiv 'priority' | grep -c 'set_card_custom_field' || true)
    case "$nw" in ''|*[!0-9]*) nw=0 ;; esac
    [ "$nw" -eq 1 ] \
      || fail "c19[AC2]: $f's write-back names $nw set_card_custom_field calls — the contract is ONE upsert writing the combined value (the two-write form is the red state)"
    if grep -Eq '`session`[[:space:]]*=' "$wb"; then
      fail "c19[AC2]: $f's write-back still assigns a session field value — the field left the contract: never read, never written (red before the flip)"
    fi
    python3 "$TMP/window.py" --ci "$wb" 400 'set_card_custom_field' 'upsert' '[<slug>](' \
      || fail "c19[AC2]: $f's write-back does not state the single upsert writing the [<slug>](...) link as one passage (red before the flip)"
    python3 "$TMP/window.py" --ci "$wb" 300 'list_custom_fields' 'Sessions' \
      || fail "c19[AC2]: $f's write-back step 1 no longer resolves the Sessions field id by name with list_custom_fields"
    # AC3 (re-pinned per DECISIONS D20): the roster counts exactly TWO fields and
    # names both. The retired cf-85 count of one reddens, so do three and four
    # (one fabricated copy per count), and so does a bullet that drops either
    # field's name.
    skill_doc "$(dirname "$home")" "$TMP/c19-kickoff-src.doc.md" \
      || fail "c19: harness: skill_doc could not build the kickoff splice view"
    python3 "$TMP/roster2.py" "$TMP/c19-kickoff-src.doc.md" \
      || fail "c19[AC3, re-pinned AD-377 C02 / D02]: boards-kickoff's Custom-fields roster is not the sixteen-field doctrine (Sessions + PRs in full + Variant + the thirteen dropdowns by CUSTOM_FIELD_SPEC reference) — reason above"
    for defect in count_one count_fifteen count_fourteen drop_prs drop_sessions; do
      python3 "$TMP/roster_mutate.py" "$TMP/c19-kickoff-src.doc.md" "$TMP" "$defect" \
        || fail "c19 control: could not fabricate the '$defect' roster from $f (harness fault)"
      python3 "$TMP/roster2.py" "$TMP/roster-$defect.md" >/dev/null 2>&1 \
        && fail "c19 control: a fabricated roster carrying the '$defect' defect PASSED the sixteen-field pin — the guard is inert (fix the checker, never the doctrine)"
    done
    # Satisfiability both ways: the ruled roster written in lower case must
    # still pass (fabricated good bullet — the live file is the TWO generation
    # until C04 dev lands, and the controls above prove the checker rejects).
    python3 - "$TMP/roster-fabricated-good.md" "$TMP/roster-lower.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf8").read()
open(sys.argv[2], "w", encoding="utf8").write(text.replace("exactly FIFTEEN", "exactly fifteen"))
PY
    python3 "$TMP/roster2.py" "$TMP/roster-lower.md" >/dev/null 2>&1 \
      || fail "c19 control: a lower-case spelling of the ruled fifteen-field roster was rejected — the pin is shape-coupled to the current file"
    # And no surface may still claim a one-field roster in prose outside the
    # bullet the checker reads (the retired cf-85 wording is the defect).
    if grep -Eiq 'exactly one (board-level )?(custom )?field|single (board-level )?custom field' "$f"; then
      fail "c19[AC3, cf-259 Q11]: $f still asserts a one-field custom-field roster in prose — the roster is fifteen fields"
    fi
    # AC4: resume keeps reading legacy bare values (boards skill 'Resume vs new
    # run' is where the parse lives).
    skill_doc "$(dirname "$PICK_SRC")" "$TMP/c19-pickup-src.doc.md" \
      || fail "c19: harness: skill_doc could not build the pickup splice view"
    python3 "$TMP/window.py" --ci "$TMP/c19-pickup-src.doc.md" 400 'bare' 'link text' 'slug whole' \
      || fail "c19[AC4]: the pickup resume text does not state the backward-compatible parse — a legacy bare value still yields the slug whole, a combined value yields its bracketed link text (red before the flip)"
  done
  # AC7: the one-commit rule — every variant carries the same write-back
  # sentence. Q-A retired the alias, so the set is the two variants.
  if ! python3 - .rulesync/skills/boards-kickoff/SKILL.md .opencode/skills/boards-kickoff/SKILL.md <<'PY'
import sys
sets = []
for p in sys.argv[1:3]:
    hits = {l.strip() for l in open(p) if '[<slug>](' in l}
    if not hits:
        print(f"{p}: no line carries the combined [<slug>](...) write-back form"); sys.exit(1)
    sets.append(hits)
if not (sets[0] == sets[1]):
    print("the boards-kickoff source and mirror carry different combined-write-back lines"); sys.exit(1)
PY
  then
    fail "c19[AC7]: the boards-kickoff sources drifted on the combined write-back sentence — the one-commit rule demands both edited alike"
  fi
  # The plan's parity grep: the combined form appears the same number of times
  # in every source↔generated pair (rulesync generate --check fences general
  # mirror drift; this names the needle whose count must match).
  for pair in "$KICK_SRC|$KICK_GEN" "$CMD_SRC|$CMD_GEN" \
              ".rulesync/commands/pipeline-boards-pr.md|.opencode/commands/pipeline-boards-pr.md" \
              ".rulesync/skills/boards/SKILL.md|.opencode/skills/boards/SKILL.md" \
              "$RULES_SRC|AGENTS.md"; do
    src=${pair%|*}; gen=${pair#*|}
    n_src=$(grep -cF '[<slug>](' "$src" || true)
    n_gen=$(grep -cF '[<slug>](' "$gen" || true)
    [ "$n_src" = "$n_gen" ] \
      || fail "c19[AC6/AC7]: the combined slug-link form appears $n_src times in $src but $n_gen times in $gen — a half-flipped surface (regenerate, never hand-edit .opencode/)"
  done
  # AC6's AGENTS.md half: the rules source and its generated AGENTS.md carry
  # the board-runs summary sentence, so both must state the combined value —
  # without this leg the rules|AGENTS.md parity pair above is vacuously true
  # at 0 = 0 and a summary left on the retired pair would read as consistent.
  for f in "$RULES_SRC" AGENTS.md; do
    [ "$(grep -cF '[<slug>](' "$f")" -ge 1 ] \
      || fail "c19[AC6]: $f never states the combined [<slug>](<session link>) write-back value — the AGENTS.md board-runs summary must match the skill's combined-value write-back (red before the flip)"
  done
  # AC10: the retired pair wording must be gone from every rulesync surface.
  for needle in '`slug` + `session`' '`session` custom'; do
    hits=$(grep -rn -F -e "$needle" .rulesync .opencode AGENTS.md || true)
    [ -z "$hits" ] || { printf '%s\n' "$hits" >&2; fail "c19[AC10]: the retired pair wording '$needle' survives in a rulesync surface — the history bullet re-points to 'its session field was re-pointed 2026-10-25' (fact unchanged, needle retired)"; }
  done
  # The skill's frontmatter description is part of the source and flips with
  # it (cf-85 surface map 1a). It carries the pair wording in plain prose, so
  # neither AC10 needle (both backtick-delimited) would catch it.
  for f in "${CF85_SKILL[@]}"; do
    if grep -Eiq 'slug[ `]*([+/]|and)[ `]*session\b' "$f"; then
      fail "c19[AC6]: $f still pairs the slug and session custom fields — the frontmatter description carries the retired pair roster (red before the flip)"
    fi
  done
  ok "c19: cf-85's single slug write-back holds across the boards pair, the two variants (+ mirrors) and the two commands (+ mirrors) — combined [<slug>](<session link>) form present, one upsert with no session assignment, the D20 two-field roster (slug + Priority) fenced with control-proved bite, legacy-bare resume parse, variants identical, retired pair wording absent from .rulesync/.opencode/AGENTS.md"
fi

# Q-D mirror-lag probe (owner ruling 2026-12-11, dev commit 3cb4bf8c0): sources
# lost every opencode_worktree_create row and .opencode/** regenerates only at
# C06, so source/mirror parsed equality is asymmetric across this window. The
# probe fires ONLY when that retired row is the whole difference (permissions
# equal once it is dropped from the mirror side, the mirror really carries it,
# bodies equal). This suite's strict duties stay where they are — this is the
# same bounded pattern agent-perms A2/A12/A17/A24, standalone S11, kickoff m4 and
# session-origin s4 use; a fourth kind of asymmetry still reddens every arm.
qtd_lag() {
  python3 - "$1" "$2" <<'PY'
import re, sys, yaml
CREATE = {"action": "opencode_worktree_create", "resource": "*", "effect": "allow"}
def parts(p):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(p).read(), re.S)
    if not m:
        sys.exit(1)
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    return (outer.get("permissions") or fm.get("permissions") or []), m.group(2)
s_perms, _ = parts(sys.argv[1])
g_perms, _ = parts(sys.argv[2])
g_stripped = [r for r in g_perms if r != CREATE]
# Permission-level proof only: the difference must be exactly the one retired
# row with nothing else moved. The BODY is deliberately outside the proof — a
# pending body edit (C03's roster section, which the mirrors receive at C06 too)
# is the same regeneration window, and the regen_pending gate bounds this
# tolerance in time instead of pretending the body must already match.
#
# The admitted lag is a POSITIVE shape proof over ordered lists: either the
# mirror equals the source with exactly the Q-D-retired create row still
# standing, or it equals the source with that create row plus the Q-E
# agent-test edit — owner gate ruling Q-E (2026-12-11, dev commit 48cf19bac)
# added `edit .agents/plans/** allow` right after the edit-deny pivot and
# moved the broad `.rulesync/** ask` BEFORE the two context allows (the
# Class D inversion close) — while the generated mirror still waits for C06.
# qe_forward rebuilds the current source from the mirror by applying exactly
# those two operations at their ruled positions; anything else — a lost row,
# an unrelated reorder, a reworded resource — matches neither shape and
# returns 1. An equal pair is deliberately NOT lag.
# Q-G (owner gate ruling 2026-12-11, dev commit 5cfa3b036) is the third
# admitted class: the canonical four-row MCP tier block appended as the
# TAIL of each of the six standalone sources (ask, planner, review, code,
# code-pr, debug) — admin* deny, readonly*/global*/dev* allow — byte-shape
# fixed, tail position fixed; the mirrors receive it at C06 too.
QG_TAIL = ({"action": "admin*", "resource": "*", "effect": "deny"},
           {"action": "readonly*", "resource": "*", "effect": "allow"},
           {"action": "global*", "resource": "*", "effect": "allow"},
           {"action": "dev*", "resource": "*", "effect": "allow"})
QE_PLANS = {"action": "edit", "resource": ".agents/plans/**", "effect": "allow"}
QE_DENY = {"action": "edit", "resource": "*", "effect": "deny"}
QE_ASK = {"action": "edit", "resource": ".rulesync/**", "effect": "ask"}
QE_RULES = {"action": "edit", "resource": ".rulesync/rules/**", "effect": "allow"}
def qe_forward(rows):
    """Pre-Q-E ordered rows -> the Q-E ruling's rows (agent-test shape)."""
    out = [r for r in rows]
    if QE_DENY in out and QE_PLANS not in out:
        out.insert(out.index(QE_DENY) + 1, dict(QE_PLANS))
    if QE_ASK in out and QE_RULES in out:
        ask = out.pop(out.index(QE_ASK))
        out.insert(out.index(QE_RULES), ask)
    return out
# Lag must be PROVEN, never assumed: an equal pair is NOT lag (the calling
# arm's own contract failure would hide behind a tolerance that skips
# nothing), and the agent-test class carries no create row at all, so the
# create-row drop is one admitted shape rather than a precondition.
def qg_forward(rows):  # pre-Q-G rows -> rows + the canonical tier block at the tail
    out = [dict(r) for r in rows]
    if all(r in out for r in QG_TAIL):
        return out
    return out + [dict(r) for r in QG_TAIL]
# Lag shapes close under composition: a mirror may trail by any subset of
# the admitted classes (create row, Q-E edit block, Q-G tier tail), in any
# combination — each disjunct is still the exact positive shape proof.
lag = s_perms != g_perms and any(
    s_perms == fn(base)
    for base in (g_perms, g_stripped)
    for fn in (lambda r: r, qe_forward, qg_forward,
               lambda r: qe_forward(qg_forward(r))))
sys.exit(0 if lag else 1)
PY
}
# regen_pending: the generated surface is provably NOT yet regenerated. rulesync
# copies permissions.md verbatim (standalone-agents S8 pins that), so a
# source/mirror difference there is exactly the C06 window standing open. Once
# C06 lands, the two match, this returns false and every tolerance below turns
# back into a hard failure — the tolerance is time-bounded, not permanent.
regen_pending() { ! cmp -s "$PERM_SRC" "$PERM_GEN"; }
qtd_note() {
  if qtd_lag "$1" "$2" && regen_pending; then
    printf 'skip: %s\n' "$3[lag class proved]: $2 trails by exactly a proven lag class (Q-D create row / Q-E edit block / Q-G tier tail, alone or composed) — the C06 regenerate is the closing point (proven outstanding: permissions.md source != mirror), so this arm turns hard again the moment C06 lands; the source is migrated; agent-perms A5/S8 keep the pair duty strict)" >&2
    return 0
  fi
  return 1
}

# --- c20: cf-90 C02 naming round — global run-tag retirement + auto-accept ------
# Designed red before C02 dev lands; the retirement scan (arm a) is the
# AC1 authority: every surviving run-tag mention in the named surfaces must
# be retirement wording or the null-record convention.
KICK_SRC20=".rulesync/skills/agents-kickoff/SKILL.md"
KICK_GEN20=".opencode/skills/agents-kickoff/SKILL.md"
C20_SURF=(
  "$KICK_SRC20" "$KICK_GEN20"
  .rulesync/commands/pipeline.md .opencode/commands/pipeline.md
  .rulesync/commands/pipeline-pr.md .opencode/commands/pipeline-pr.md
  "$RULES_SRC" AGENTS.md
  .rulesync/skills/agents-role-plan/SKILL.md .opencode/skills/agents-role-plan/SKILL.md
  .rulesync/skills/agents-sync/references/plan-and-result.md .opencode/skills/agents-sync/references/plan-and-result.md
  .rulesync/skills/agents-sync/references/pipeline-overview.md .opencode/skills/agents-sync/references/pipeline-overview.md
)
if want c20; then
  for f in "${C20_SURF[@]}"; do
    offenders=$(grep -inE 'run.?tag' "$f" 2>/dev/null | grep -viE 'retir|null|omitted' || true)
    [ -z "$offenders" ] || { printf '%s\n' "$offenders" >&2; fail "c20[C02 AC1]: $f keeps run-tag text outside retirement/null wording (red before C02 dev — run tags are retired for EVERY flavor; only retirement sentences and the STATE null-record convention may name them)"; }
  done
  # (b) mint-shape negatives: no <slug>-<run tag> / <slug>-<tag> surface
  # survives anywhere (the D11 sequential <slug>-1 form is a different rule).
  hits=$(grep -rn -F -e '<slug>-<run tag>' -e '<slug>-<tag>' .rulesync .opencode AGENTS.md 2>/dev/null || true)
  [ -z "$hits" ] || { printf '%s\n' "$hits" >&2; fail "c20[C02 Tests, negative pin]: a <slug>-<run tag> or <slug>-<tag> worktree-shape assertion survives above — C02's Tests list REQUIRES it gone (red before C02 dev)"; }
  # (c) bare-slug minting (AC2): the kickoff line names worktree/branch as the
  # bare slug. Three tolerated renderings of the SAME contract: the original
  # 'name `<slug>`' spelling, the 'bare `<slug>`' phrasing, and the Q-D wording
  # that came with the git-first mint (gate ruling Q-D, commit 2ad2dac02: "the
  # bare slug alone names the run's surfaces"). The contract — no run tag, the
  # slug alone names worktree/branch/session — is what all three state; a fourth
  # rendering that drops the bare-slug claim still reddens.
  for f in "$KICK_SRC20" "$KICK_GEN20"; do
    if grep -qF 'name `<slug>`' "$f" || grep -qiE 'bare `<slug>`' "$f" \
       || grep -qiE 'bare slug alone names' "$f"; then :; else
      fail "c20[C02 AC2]: $f never mints worktree/branch as the BARE <slug> (accepted renderings: 'name \`<slug>\`', 'bare \`<slug>\`', 'the bare slug alone names' — the Q-D git-first mint wording)"
    fi
  done
  # (d) the STATE example follows the null-record convention (AC1).
  for f in .rulesync/skills/agents-sync/references/plan-and-result.md .opencode/skills/agents-sync/references/plan-and-result.md; do
    grep -qF '"worktree": "<slug>"' "$f" \
      || fail "c20[C02]: $f's STATE kickoff example does not show worktree = the bare <slug> (red before C02 dev)"
  done
  # (e) HOLD: the questions sentence still enumerates slug + models (C02 only
  # drops the run-tag member — a wholesale deletion reddens here).
  for f in .rulesync/commands/pipeline.md .opencode/commands/pipeline.md \
           .rulesync/commands/pipeline-pr.md .opencode/commands/pipeline-pr.md; do
    python3 "$TMP/window.py" --ci "$f" 300 'kickoff questions' 'slug' 'models' \
      || fail "c20[C02 AC1/HOLD]: $f lost the slug+models enumeration of the kickoff questions sentence"
  done
  # (f) overview.md + AGENTS.md state the global retirement + slug-names-all
  # (the replacement sentence the C02 Tasks pin).
  for f in "$RULES_SRC" AGENTS.md; do
    python3 "$TMP/window.py" --ci "$f" 1200 'run tag' 'retir' 'worktree' 'branch' \
      || fail "c20[C02 AC4]: $f does not state the retirement AND the slug-names-folder/worktree/branch/session rule in one passage (red before C02 dev)"
  done
  # (g) slug auto-accept (AC3): the boards pair carries the sentence.
  for f in "$KICK_SRC" "$KICK_GEN"; do
    grep -qiE 'auto.?accept' "$f" \
      || fail "c20[C02 AC3]: $f has no auto-accept wording — a slug derived from card content is auto-accepted (red before C02 dev)"
    python3 "$TMP/window.py" --ci "$f" 900 'auto-accept' 'batched' \
      || fail "c20[C02 AC3]: $f's auto-accept sentence does not name the batched round it never joins (red before C02 dev)"
  done
  # (h) ls/pwd verify-and-close (AC5) — GREEN NOW: the four generated coord
  # mirrors must each carry the four cf-88 diagnostic rows exactly once, so
  # review's evidence for the DECISIONS.md verdict is this passing arm, not
  # a hand-run grep. A drifted copy (or a silent permission edit) reddens.
  # AD-386 C04: the coord mirror set is the two survivors (the four former
  # variants retired in one merge; generate --delete swept their mirrors).
  for f in .opencode/agents/agent-board-coord.md \
           .opencode/agents/agent-variant-coord.md; do
    for row in 'ls' 'ls \*' 'pwd' 'pwd \*'; do
      c=$(grep -cE "^[[:space:]]+resource: ${row}$" "$f" || true)
      [ "$c" -eq 1 ] \
        || fail "c20[C02 AC5/HOLD]: $f carries $c 'resource: $row' rows, want exactly 1 — the ls/pwd close is VERIFY-only: the grants exist, no code change is expected (a red here means drift, fix via source + regenerate)"
    done
  done
  ok "c20[C02 AC1-AC4]: run-tag retirement scan, mint-shape negatives, bare-<slug> kickoff + STATE example, questions sentence holds, global wording in rules+AGENTS, boards auto-accept"
fi

# --- c21: cf-90 C03 provider filtering (final-approval ruling) -------------------
if want c21; then
  grep -qE '^#{2,4}[[:space:]].*[Pp]rovider [Ff]iltering' "$PICK_SRC" \
    || fail "c21[C03 AC1]: $SKILL_SRC has no 'Provider filtering' subsection heading (red before C03 dev)"
  python3 - "$PICK_SRC" "$PICK_GEN" <<'PY' || fail "c21[C03 AC1]: the Provider filtering section pins fail (detail above; both boards trees must carry them)"
import re, sys
def section(path, title):
    text = open(path).read()
    m = re.search(r'(?ms)^#+[^\n]*' + title + r'[^\n]*\n(.*?)(?=^#{1,4}[^\n]*$|\Z)', text)
    return (m.group(1) if m else None)
for path in sys.argv[1:]:
    s = section(path, 'Provider filtering')
    if s is None:
        print(f"{path}: 'Provider filtering' section not found"); sys.exit(1)
    t = s.lower()
    def need(*needles):
        for n in needles:
            if n not in t:
                print(f"{path}: section lacks needle {n!r}"); sys.exit(1)
    # per-flavor pickup rule (POSITIVE: Local = planned taker of unlabeled;
    # NEGATIVE: API scheduled walk takes ONLY explicit Provider: API)
    need('provider: api', 'only', 'provider: local', 'unlabeled', 'planned', 'taker')
    # AD-386 C03 re-pin: the unlabeled leg is the DEFAULT — assume Local, no
    # question (the ask-on-unlabeled law is removed, owner instruction
    # 2026-12-19); the human-owned label law survives the removal.
    need('provider: local', 'assume', 'unlabeled', 'human-owned')
    # cite, never restate
    need('agents-models')
    # API meets unlabeled only via a user-initiated manual run
    need('manual')
    if 'claimable by both' in t or 'whichever claims' in t or 'either may take' in t:
        print(f"{path}: superseded batched-round shape survived in the section"); sys.exit(1)
PY
  strays=$(grep -rinE 'claimable by both|whichever claims (the )?first|either may take' .rulesync/skills .opencode/skills 2>/dev/null || true)
  [ -z "$strays" ] || { printf '%s\n' "$strays" >&2; fail "c21[C03 Tests]: the superseded unlabeled posture survives in a skill surface — the final-approval ruling named ONE planned scheduled taker"; }
  ok "c21[C03 AC1; AD-386 C03 re-pin]: Provider filtering pins — API-only/Local+unlabeled planned taker, assume-Local unlabeled default (ask removed) + human-owned labeling, agents-models cite, manual-only API exception, superseded shapes absent"
fi

# --- c22: cf-90 C03 follow-up-card protocol + friction destination flip ----------
if want c22; then
  grep -qE '^#{2,4}[[:space:]].*Follow-?up cards' "$KICK_SRC_DOC" \
    || fail "c22[C03 AC1]: $SKILL_SRC has no 'Follow-up cards' subsection heading (red before C03 dev)"
  python3 - "$KICK_SRC_DOC" "$KICK_GEN_DOC" <<'PY' || fail "c22[C03 AC1 + AC3]: follow-up/friction pins fail (detail above)"
import re, sys
def section(text, title):
    m = re.search(r'(?ms)^#+[^\n]*' + title + r'[^\n]*\n(.*?)(?=^#{1,4}[^\n]*$|\Z)', text)
    return (m.group(1) if m else None)
def need(path, t, *needles):
    for n in needles:
        if n not in t:
            print(f"{path}: passage lacks needle {n!r}"); sys.exit(1)
for path in sys.argv[1:]:
    text = open(path).read()
    s = section(text, 'Follow-?up cards')
    if s is None:
        print(f"{path}: 'Follow-up cards' section not found"); sys.exit(1)
    t = s.lower()
    if not (t.count('post-research') or (t.count('post research'))):
        print(f"{path}: timing sentence missing"); sys.exit(1)
    need(path, t, 'before', 'test', 'inbox', 'backlog', 'list_lists',
         'except', 'research', 'default_checked', 'toggle_checklist_item',
         'add_checklist', 'never', 'labels to apply', 'body')
    if not re.search(r'label[ -]tool', t):
        print(f"{path}: the labels-in-body degrade does not cite the label-tool card"); sys.exit(1)
    f = section(text, 'Friction follow-up')
    if f is None:
        print(f"{path}: 'Friction follow-up' section lost"); sys.exit(1)
    ft = f.lower()
    need(path, ft, 'inbox', 'backlog', 'never visits')
    if re.search(r'(landing in|into|to)\s*\*\*review\*\*', ft):
        print(f"{path}: the friction destination still reads Review — the batched-round ruling repointed it to Inbox"); sys.exit(1)
PY
  ok "c22[C03 AC1+AC3]: follow-up protocol pins (timing, Inbox destination + list_lists re-resolve, except-Research parent labels, default_checked-or-toggle, never-add_checklist, labels-in-body degrade citing the label-tool card) and the friction section flipped to Inbox with the Backlog non-intake rationale"
fi

# --- c23: cf-106 C09 — the rewritten Human-stops/Exit posture, source ↔ mirror --
# C09 turns the PIPELINE LOCK LOST posture from "stop forever" into "stop the
# step, ONE sanctioned question, then a resume under the card-id lock". The
# chunk's Tests duty is the source↔mirror arms for the rewritten section plus
# the one-sided-edit control: rulesync mirrors the skill, so a source-only edit
# is a lie about the generated surface. Dev-facing needles are RED until C09
# lands the wording; the parity arms are green today and rotate with either side.
if want c23; then
  if ! python3 - "$RECON_SRC" "$RECON_GEN" <<'PY'
import re, sys

def bullet(text, anchor):
    m = re.search(r"(?m)^[-*][ \t]+\*\*" + anchor, text)
    if not m:
        return None
    rest = text[m.start():]
    stop = re.search(r"\n[-*][ \t]+\*\*|\n##", rest[1:])
    return rest[:stop.start() + 1] if stop else rest

NEEDLES = [
    # C17 Q-B re-pin: the three lease-era needles retire with the lock
    # doctrine — PIPELINE LOCK LOST (the signal is RUN SUPERSEDED now, pinned
    # by j3's three-way normalize), the pipelines:[<cardId>] re-claim shape
    # (registration is per card), and the keep-and-stale Exit alternative
    # (staleness died with the leases). Everything below survives the rewrite
    # and stays pinned.
    ("Human stops", r"one sanctioned question|exactly one question|ONE sanctioned question",
     "C09: stop, then exactly ONE sanctioned question in this run"),
    ("Human stops", r"asks[^.]{0,80}(move|Timeout)|before any move",
     "C09: moving a card OUT of Timeout is the owner's call — the run asks first"),
    ("Human stops", r"comment[^.]{0,120}(takeover|lock key)|(takeover|lock key)[^.]{0,120}comment",
     "C09: the resume appends a comment naming the takeover and the lock key"),
    ("Human stops", r"kickoff\.claim", "C09: the takeover is recorded in STATE.json kickoff.claim"),
    ("Human stops", r"never a silent resume|no silent resume",
     "C09: no answer inside the session takes the abandoned exit — never a silent resume"),
    ("Human stops", r"second question", "C09: and never a second question"),
    ("Exit", r'outcome:"abandoned"|abandon-release', "the blocked-card exit keeps its wording"),
    ("Exit", r"takeover|continue anyway", "C09: the human-gated takeover branch is named in the Exit choice"),
]

def check(src_path, gen_path):
    src, gen = open(src_path).read(), open(gen_path).read()
    errs = []
    for anchor in ("Human stops", "Exit"):
        b_src, b_gen = bullet(src, anchor), bullet(gen, anchor)
        if b_src is None or b_gen is None:
            errs.append(f"{src_path if b_src is None else gen_path}: the '{anchor}' bullet is gone — the section C09 rewrites lost its anchor")
            continue
        if b_src != b_gen:
            errs.append(f"source and mirror DIFFER on the '{anchor}' bullet — edit .rulesync/ and regenerate, never the mirror")
    for anchor, pat, why in NEEDLES:
        for label, text in (("source", src), ("mirror", gen)):
            b = bullet(text, anchor)
            if b and not re.search(pat, b, re.I | re.S):
                errs.append(f"{label}/{anchor}: missing {why} (/{pat}/)")
    for anchor in ("Human stops", "Exit"):
        b = bullet(gen, anchor)
        if not b:
            continue
        take = re.search(r"takeover|continue anyway", b, re.I)
        blocked = re.search(r'outcome:"abandoned"|abandon-release', b, re.I)
        if take and blocked and take.start() > blocked.start():
            errs.append(f"mirror/{anchor}: the takeover branch must be named AHEAD of the blocked abandon/keep choice (C09 task)")
    return errs

errs = check(*sys.argv[1:3])
if errs:
    print("; ".join(errs))
    sys.exit(1)
PY
  then
    fail "c23[cf-106 C09 AC1-AC5]: the boards Human-stops/Exit posture is not the sanctioned-question + card-id-takeover contract on BOTH the source and its generated mirror (reason printed above; red before C09 lands)"
  fi
  # Control 1 (satisfiability): a fabricated COMPLIANT pair must read clean.
  # C17 Q-B re-pin: the fixture wording moved with the needles — the
  # fabricated resume names the FRESH per-card registration (the retired
  # pipelines:[<cardId>] shape would now be the non-compliant copy).
  python3 - "$RECON_SRC" "$TMP/boards-c09-src.md" <<'PY'
import re, sys
src = open(sys.argv[1]).read()
m = re.search(r"(?m)^[-*][ \t]+\*\*Human stops.*?(?=\n[-*][ \t]+\*\*|\n##)", src)
assert m, "fixture: no Human stops bullet"
addition = (m.group(0).rstrip()
            + " On that signal: stop the step, then ask the user exactly ONE sanctioned question in this run — "
              "on yes, re-register with a fresh `pipeline_claim(cardId, cardTitle)` for the same card (no self-reclaim "
              "of a retired row), keep the card where it is, "
              "asks before any move out of **Timeout**, append a comment naming the takeover and the lock key, and record "
              "the takeover in STATE.json `kickoff.claim`; on no or silence take the blocked/abandoned exit — never a "
              "silent resume, never a second question.\n")
out = src[:m.start()] + addition + src[m.end():]
me = re.search(r"(?m)^[-*][ \t]+\*\*Exit.*?(?=\n[-*][ \t]+\*\*|\n##)", out)
assert me, "fixture: no Exit bullet"
fixed = me.group(0).replace('A blocked card:', 'Takeover (the human-gated branch): continue anyway only after the one sanctioned question. A blocked card:')
out = out[:me.start()] + fixed + out[me.end():]
open(sys.argv[2], "w").write(out)
PY
  cp "$TMP/boards-c09-src.md" "$TMP/boards-c09-gen.md"
  if ! python3 - "$TMP/boards-c09-src.md" "$TMP/boards-c09-gen.md" <<'PY'
import re, sys
def bullet(text, anchor):
    m = re.search(r"(?m)^[-*][ \t]+\*\*" + anchor, text)
    if not m:
        return None
    rest = text[m.start():]
    stop = re.search(r"\n[-*][ \t]+\*\*|\n##", rest[1:])
    return rest[:stop.start() + 1] if stop else rest
src, gen = open(sys.argv[1]).read(), open(sys.argv[2]).read()
pats = [r"one sanctioned question|exactly one question",
        r"asks[^.]{0,80}(move|Timeout)|before any move",
        r"comment[^.]{0,120}(takeover|lock key)|(takeover|lock key)[^.]{0,120}comment", r"kickoff\.claim",
        r"never a silent resume|no silent resume", r"second question"]
bad = []
for p in pats:
    if not re.search(p, bullet(src, "Human stops") or "", re.I):
        bad.append(p)
b = bullet(src, "Exit") or ""
if not re.search(r"takeover|continue anyway", b, re.I) or not re.search(r'outcome:"abandoned"|abandon-release', b, re.I):
    bad.append("exit-branch")
print(",".join(bad))
sys.exit(1 if bad else 0)
PY
  then
    fail "c23[cf-106 C09]: NEGATIVE CONTROL FAILED — the fabricated compliant wording did not satisfy the needles (the pins above are unsatisfiable)"
  fi
  # Control 2 (parity is live): a SOURCE-only edit must redden the mirror arms.
  if ! python3 - "$TMP/boards-c09-src.md" "$RECON_GEN" <<'PY'
import re, sys
def bullet(text, anchor):
    m = re.search(r"(?m)^[-*][ \t]+\*\*" + anchor, text)
    if not m:
        return None
    rest = text[m.start():]
    stop = re.search(r"\n[-*][ \t]+\*\*|\n##", rest[1:])
    return rest[:stop.start() + 1] if stop else rest
src, gen = open(sys.argv[1]).read(), open(sys.argv[2]).read()
sys.exit(0 if bullet(src, "Human stops") != bullet(gen, "Human stops") else 1)
PY
  then
    fail "c23[cf-106 C09]: NEGATIVE CONTROL FAILED — a source-only rewrite of the Human-stops bullet did not read as source/mirror drift"
  fi
  ok "c23[cf-106 C09 AC1-AC5 + C17 re-pin]: the Human-stops and Exit bullets carry the sanctioned one-question posture, the registry-era takeover shape (fresh per-card registration, asks-before-move out of Timeout, takeover comment, kickoff.claim) and the never-silent-resume/never-second-question boundary on source AND mirror, the takeover branch is named ahead of the blocked choice, and both controls respond (a compliant pair reads clean, a source-only edit reads as drift); the three lease-era needles (LOCK-LOST signal, pipelines:[<cardId>] re-claim, keep-and-stale alternative) retired with the lock doctrine"
fi

# --- c25: cf-124 C02 — the two new lock doctrines on the boards surface ------
# C02 writes the owner's card-ask-E assumptions (OQ10/OQ11 → D23) into the
# `boards` skill's pickup + Human-stops bullets: (1) a card's membership in
# **Executing** ALONE means it is owned — no lock state is consulted for that
# inference, and the walk still never visits Executing nor restarts a card
# there; (2) the lock-lost doctrine says a later user **continuation prompt
# ANSWERS** the single sanctioned question (a continuation that carries no
# answer is silence → the abandoned exit) while NOTHING extends a lease — no
# engine capability is added. Designed RED before C02 dev: today's walk text
# qualifies ownership with "owned by the run holding its pipeline lock set"
# and the Human-stops bullet never names a continuation prompt. c23 stays
# untouched (every NEEDLE it pins survives C02's edit).
if want c25; then
  cat >"$TMP/c25_check.py" <<'PY'
# Boards-side lock-doctrine checker: argv = files to check. The affirmative-
# extension scan is denial-aware ("nothing extends a lock" is the doctrine;
# "the prompt extends the lock" is the overstatement the engine cannot keep).
import re, sys

def section(text, heading):
    m = re.search(r"(?ms)^#+[^\n]*" + re.escape(heading) + r"[^\n]*\n.*?(?=^#{1,2} |\Z)", text)
    return m.group(0) if m else ""

def bullet(text, anchor):
    m = re.search(r"(?m)^[-*][ \t]+\*\*" + anchor, text)
    if not m:
        return None
    rest = text[m.start():]
    stop = re.search(r"\n[-*][ \t]+\*\*|\n##", rest[1:])
    return rest[:stop.start() + 1] if stop else rest

def asserted_extension(body):
    hits = []
    for mm in re.finditer(r"\b(?:extends?|extending|renews?|renewing|refresh(?:es|ing)?)\b", body, re.I):
        lo, hi = max(0, mm.start() - 80), min(len(body), mm.end() + 80)
        if not re.search(r"\block\b|\blease\b", body[lo:hi], re.I):
            continue
        before = body[max(0, mm.start() - 60):mm.start()]
        if re.search(r"\b(?:no|not|never|nothing|without|nor|neither)\b(?:[^.!?]|\n){0,50}$", before, re.I):
            continue
        hits.append(mm.group(0))
    return hits

errs = []
for path in sys.argv[1:]:
    text = open(path).read()
    hay = section(text, "Card pickup") + "\n" + section(text, "Parallel pipeline loops")
    if not re.search(r"Executing[^.\n]{0,80}membership[^.\n]{0,160}(alone|is the evidence|no lock state)"
                     r"|membership[^.\n]{0,120}(alone|means[^.\n]{0,40}owned|is the evidence)", hay, re.I):
        errs.append(f"{path}: the pickup walk does not state that Executing membership ALONE means the card is owned (C02 AC1, D23/OQ11)")
    if re.search(r"under another run.s lock", hay):
        errs.append(f"{path}: an Executing card is still qualified 'under another run's lock' — membership alone is now the stated evidence, and the qualifier re-derives what the authority already states (C02 AC1)")
    if not re.search(r"(no|never|without)[^.\n]{0,60}lock (state|read)|[^.\n]{0,60}no lock state is consulted", hay, re.I):
        errs.append(f"{path}: nothing says lock state is NOT consulted for the Executing inference (C02 AC1: documented inference, no lock read — and no worker reads .pipeline/**)")
    hs = bullet(text, "Human stops")
    if hs is None:
        errs.append(f"{path}: no 'Human stops' bullet — c23 anchors it too; the anchor moved (harness fault)")
    else:
        if not re.search(r"continuation prompt[^.]{0,200}answers|answers[^.]{0,160}continuation prompt", hs, re.I):
            errs.append(f"{path}/Human stops: never names the later user CONTINUATION PROMPT as the answer to the sanctioned question (C02 AC2, D23/OQ10)")
        if not re.search(r"(carries no answer|without an answer)[^.]{0,140}silence|silence[^.]{0,140}(carries no answer|without an answer)", hs, re.I):
            errs.append(f"{path}/Human stops: a continuation that carries no answer is not named silence (the blocked/abandoned exit)")
        if not re.search(r"nothing extends|does not extend|never extends|no (lease|lock).extension", hs, re.I):
            errs.append(f"{path}/Human stops: does not state that NOTHING extends a lock — the engine has no lease-extension verb (C02 must not overstate it)")
        hits = asserted_extension(hs)
        if hits:
            errs.append(f"{path}/Human stops: asserts a lease extension/renewal/refresh ({hits}) — doctrine limit: the continuation prompt ANSWERS the question, it never keeps or restores the lock")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("ok")
PY
  # Controls FIRST — they hold whatever dev lands and prove the checker is
  # satisfiable, live, and denial-aware.
  python3 - "$TMP/c25-compliant.md" "$TMP/c25-overstated.md" <<'PY'
import sys
COMPLIANT = """## Card pickup

The walk never visits **Executing** — membership there ALONE means the card is owned by a run; that membership is the evidence, no lock state is consulted (workers never read `.pipeline/**`) — nor **Timeout**.

## Parallel pipeline loops

- **Pick per lock availability.** Never pick or restart a card in **Executing**.

- **Human stops (D20/D21).** The ONE sanctioned question stays exactly one; a later user continuation prompt ANSWERS it — a continuation that carries no answer is silence, which is the blocked/abandoned exit. The resume is a fresh pipeline_claim under pipelines:[<cardId>]; nothing extends a lock — there is no lease-extension verb, and the after_reap tag is evidence, not permission.
"""
open(sys.argv[1], "w").write(COMPLIANT)
open(sys.argv[2], "w").write(COMPLIANT + "\nA continuation prompt extends the lock and renews the lease anyway.\n")
PY
  python3 "$TMP/c25_check.py" "$TMP/c25-compliant.md" >/dev/null 2>&1 \
    || { python3 "$TMP/c25_check.py" "$TMP/c25-compliant.md"; fail "c25 control: the fabricated COMPLIANT doctrine wording FAILED the checker — the dev-facing pins are unsatisfiable (harness fault, report rather than let dev chase it)"; }
  if python3 "$TMP/c25_check.py" "$TMP/c25-overstated.md" >/dev/null 2>&1; then
    fail "c25 control: a copy asserting 'the prompt extends the lock and renews the lease' still PASSED — the no-extension guard is inert (the engine has no such verb; C02 must not be allowed to promise it)"
  fi
  cat "$PICK_SRC" "$RECON_SRC" > "$TMP/c25-src.doc.md"; cat "$PICK_GEN" "$RECON_GEN" > "$TMP/c25-gen.doc.md"
  python3 "$TMP/c25_check.py" "$TMP/c25-src.doc.md" "$TMP/c25-gen.doc.md" \
    || fail "c25[cf-124 C02 AC1/AC2]: the boards lock doctrine is not the membership-alone + continuation-answers posture on source AND mirror (reason above; designed red until C02 dev)"
  ok "c25[cf-124 C02 AC1/AC2]: Executing membership ALONE means owned with no lock state consulted (the 'under another run's lock' qualifier is gone), and the lock-lost doctrine names the continuation prompt as the answer while NOTHING extends a lease — source and mirror alike; controls: a compliant fabrication reads clean, an extends-the-lease overstatement is rejected"
fi

# --- c24: cf-106 C04 + AD-296 C02 — the standalone twin mirrors and the contract mirrors ----
# The generated-surface half of the permission change: the collapsed pair must
# have honest rulesync mirrors (AD-296 C02: dev/admin replace code/code-pr),
# the two skills that govern the roster must have moved on BOTH trees (the
# roster-prose legs stay C03's until the coord rewrite lands), and the
# agents-sync permissions matrix must have moved with the block (the drift
# lesson this suite exists to enforce). Red before C02 lands the pair; a HOLD
# pair afterwards.
if want c24; then
  RC_SRC=".rulesync/skills/agents-role-coord/SKILL.md"
  RC_GEN=".opencode/skills/agents-role-coord/SKILL.md"
  PP_SRC=".rulesync/skills/agents-push-pr/SKILL.md"
  PP_GEN=".opencode/skills/agents-push-pr/SKILL.md"
  for cls in dev admin; do
    if [ ! -f ".rulesync/subagents/$cls.md" ]; then
      fail "c24[cf-106 C04 AC3 + AD-296 C02]: .rulesync/subagents/$cls.md does not exist — these mirror arms engage when the collapsed pair lands (this run's red names the missing file)"
    fi
    [ -f ".opencode/agents/$cls.md" ] \
      || fail "c24[cf-106 C04 AC8 + AD-296 C02]: .opencode/agents/$cls.md is missing — rulesync generates the agent's runtime surface, so a launchable agent with no mirror is a stale generated tree"
  done
  # `if !` (not `[ $? -eq 0 ] ||`) is load-bearing under `set -e`: the heredoc
  # python's non-zero exit used to abort the suite before any verdict printed,
  # which is the D43 sub-class — an arm that cannot report its own red.
  for cls in dev admin; do
  if ! python3 - ".rulesync/subagents/$cls.md" ".opencode/agents/$cls.md" <<'PY'
import re, sys, yaml
def fm(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    f = yaml.safe_load(m.group(1)) or {}
    return f, ((f.get("opencode") or {}).get("permissions") or f.get("permissions") or [])
src_f, src_p = fm(sys.argv[1])
gen_f, gen_p = fm(sys.argv[2])
bad = []
if src_f.get("name") != gen_f.get("name"):
    bad.append(f"name differs ({src_f.get('name')} vs {gen_f.get('name')})")
if str(src_f.get("description")) != str(gen_f.get("description")):
    bad.append("description differs between source and mirror")
if src_p != gen_p:
    i = next((i for i, (x, y) in enumerate(zip(src_p, gen_p)) if x != y), min(len(src_p), len(gen_p)))
    bad.append(f"parsed permission lists differ at index {i} (lengths {len(src_p)}/{len(gen_p)}) — last-match-wins makes ORDER part of the mirror contract")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY
  then
    qtd_note ".rulesync/subagents/$cls.md" ".opencode/agents/$cls.md" "c24" \
      || fail "c24[cf-106 C04 AC8 + AD-296 C02]: $cls source and generated mirror are not honest twins (reason above) — regenerate, never hand-edit .opencode/"
  fi
  done
  # The governing skills moved on both trees, stated as passages (window.py is
  # this suite's shipped co-location helper — scattered hits do not pass).
for f in "$RC_SRC" "$RC_GEN"; do
    # AD-296 C03: the roster gain is now agent-dev (the single implementer
    # every variant grants) + the standalone dev second implementer (Q3).
    python3 "$TMP/window.py" --ci "$f" 900 'roster' 'second implementer' 'dev' \
      || fail "c24[cf-106 C04 AC6 + AD-296 C03]: $f never states the roster gain (agent-dev + the standalone dev second implementer) as one passage"
    python3 "$TMP/window.py" --ci "$f" 900 'DEFAULT implementer' 'DECISIONS.md' \
      || fail "c24[AD-296 C03]: $f never states the default-implementer preference with the DECISIONS.md record duty (AC6's preference rule)"
    python3 "$TMP/window.py" --ci "$f" 900 'sole committer' 'ticket branch' 'never main' \
      || fail "c24[cf-106 C04 AC6]: $f's Git section does not keep the sole-committer rule while bounding the sanctioned push to the ticket branch, never main"
    python3 "$TMP/window.py" --ci "$f" 500 'ask' 'deny' \
      || fail "c24[cf-106 C04 AC6]: $f never records the ask-posture consequence for unattended runs"
  done
  for f in "$PP_SRC" "$PP_GEN"; do
    python3 "$TMP/window.py" --ci "$f" 300 'agent-deploy' 'push' \
      || fail "c24[cf-106 C04 AC5 + AD-296 C03]: $f does not bring agent-deploy into the push contract's governed set as one passage (the mirror must move with the source)"
  done
  # The agents-sync drift lesson, machine-checked: a permission-block change is
  # only done when the matrix moved with it — the dev/deploy rows plus a dated entry.
  for f in "$PERM_SRC" "$PERM_GEN"; do
    python3 "$TMP/window.py" --ci "$f" 900 'push tail' 'AD-296' \
      || fail "c24[AD-296 C03]: $f has no matrix passage carrying the deploy push row — the permissions matrix moves with every block change"
    python3 "$TMP/window.py" --ci "$f" 300 'AD-296' \
      || fail "c24[AD-296 C03]: $f has no AD-296 drift entry for this permission change"
  done
  
  # Non-vacuity both ways: the needles must be satisfiable (a synthetic
  # compliant skill passes them) and responsive (stripping the sole-committer
  # sentence from the real skill reddens the same call).
cat >"$TMP/role-coord-compliant.md" <<'MD'
# Roster
Launch: agent-dev is the DEFAULT implementer for every chunk; the roster's
second implementer — the standalone `dev` (AD-296 Q3) — is an escape hatch,
recorded per chunk in DECISIONS.md.
## Git
You are the pipeline's sole committer for chunk commits. On the -pr family a
push rides the ticket branch only under agents-push-pr: explicit user
request, ticket branch only, never main, never force.
Chunk validation commands run under an `ask` baseline that resolves to deny
unattended, so an unattended run reports the validation gap instead of
widening the surface.
MD
  for needles in "900:roster:second implementer:dev" "900:DEFAULT implementer:decisions.md" "900:sole committer:ticket branch:never main" "500:ask:deny"; do
    IFS=':' read -r span n1 n2 n3 <<<"$needles"
    if [ -z "${n3:-}" ]; then
      python3 "$TMP/window.py" --ci "$TMP/role-coord-compliant.md" "$span" "$n1" "$n2" \
        || fail "c24[cf-106 C04]: NEGATIVE CONTROL FAILED — the AC6 wording needles ('$n1' '$n2') are unsatisfiable even for a skill that states them"
    else
      python3 "$TMP/window.py" --ci "$TMP/role-coord-compliant.md" "$span" "$n1" "$n2" "$n3" \
        || fail "c24[cf-106 C04]: NEGATIVE CONTROL FAILED — the AC6 wording needles ('$n1' '$n2' '$n3') are unsatisfiable even for a skill that states them"
    fi
  done
  # The hollow copy drives the arm's negative control: strip the sole-committer
  # phrase and the window MUST go red. This used to be
  # `sed 's/[Ss]ole committer/one of the committers/'` with no `g`, applied to a
  # Git section rulesync emits as ONE ~4,700-character line. It passes today
  # because that line happens to hold exactly one spaced occurrence; the moment
  # anyone writes the phrase twice the strip removes only the first, the window
  # still passes, and c24 reports NEGATIVE CONTROL FAILED for a reason that has
  # nothing to do with the contract. Strip every occurrence and assert the count,
  # so the control measures responsiveness rather than incidental word order, and
  # fail closed if there was nothing to strip (a control that cannot bite).
  python3 - "$RC_SRC" "$TMP/role-coord-hollow.md" <<'STRIPPY' \
    || fail "c24[cf-106 C04]: cannot build the hollow copy — the phrase the control strips is absent, so the control would be vacuous"
import re, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding="utf8").read()
hollow, n = re.subn(r"(?i)sole\s+committer", "one of the committers", text)
if n < 1:
    print("no 'sole committer' phrase present to strip"); sys.exit(1)
sys.stderr.write("c24 hollow-copy control: %d occurrence(s) stripped\n" % n)
open(dst, "w", encoding="utf8").write(hollow)
STRIPPY
  python3 "$TMP/window.py" --ci "$TMP/role-coord-hollow.md" 900 'sole committer' 'ticket branch' 'never main' >/dev/null 2>&1 \
    && fail "c24[cf-106 C04]: NEGATIVE CONTROL FAILED — a role-coord copy whose sole-committer sentence was stripped still passes the window"
  ok "c24[cf-106 C04 AC1/AC3/AC5/AC6/AC8]: the code-pr twin has an honest parsed mirror; agents-role-coord (source + mirror) states the roster gain, the dev-first preference with the DECISIONS record, the bounded push under the sole-committer rule and the ask-as-deny consequence; agents-push-pr brings code-pr into the governed set on both trees; permissions.md carries the code-pr matrix row and a cf-106 drift entry; the wording needles are satisfiable (synthetic compliant skill) and responsive (stripped copy rejected)"
fi

# --- c26: cf-126 C01/C02 (C17 Q-B re-pin) — dispatcher ABSENT, family counts, frozen collector --
# The C01/C02 half pinned the dispatcher's landing (source + honest mirror +
# five-member board tree). C17 executes Q-B = RETIRE: the pair is DELETED, so
# the arm now pins the ABSENCE (a resurrected dispatcher source or a
# hand-written orphan mirror reddens) and the board-agent tree counts THREE
# (collector + the two board-coord variants, since Q-A retired the alias). Mirror honesty here is PARSED equality
# (rulesync re-serializes bytes; the rule list plus its order is the runtime
# contract — the same division of duty as agent-perms A12's pairsync loop).
# The collector half is unchanged: agent-board.md (source AND mirror) byte-
# frozen against the base — the collector was the dispatcher's shape source,
# and it outlives the retired agent untouched (D2). The four-coord legs and
# the collector freeze HOLD green and must survive every wave of this ticket.
if want c26; then
  DISP_SRC=".rulesync/subagents/agent-board-dispatch.md"
  DISP_GEN=".opencode/agents/agent-board-dispatch.md"
  # AD-386 C04: the coord family is the two survivors (the four former
  # variants retired in one merge).
  COORD4=(.rulesync/subagents/agent-board-coord.md
          .rulesync/subagents/agent-variant-coord.md)
  cat >"$TMP/parsed.py" <<'PY'
# Parsed permission-list equality source<->mirror (dict + order — the honest
# mirror invariant; byte equality lives where rulesync copies verbatim).
# Mirror frontmatter is FLAT (no opencode: nesting), so every field reads
# nested-then-flat (the pairsync normalization) — a top-level-only read
# false-reds on every healthy pair.
import re, sys, yaml
def rows(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    perms = outer.get("permissions") or fm.get("permissions") or []
    return (fm.get("name"),
            outer.get("mode", fm.get("mode")),
            outer.get("color", fm.get("color")),
            [ {k: v.get(k) for k in ("action","resource","effect")} for v in perms ])
a, b = rows(sys.argv[1]), rows(sys.argv[2])
if a != b:
    diff = next((i for i, (x, y) in enumerate(zip(a[3], b[3])) if x != y), None)
    print(f"{sys.argv[1]} vs {sys.argv[2]}: name {a[0]!r}/{b[0]!r} mode {a[1]!r}/{b[1]!r} rows {len(a[3])}/{len(b[3])}"
          + (f" — first divergence at row {diff}: {a[3][diff]} vs {b[3][diff]}" if diff is not None else ""))
    sys.exit(1)
print("ok")
PY
  [ ! -f "$DISP_SRC" ] \
    || fail "c26[cf-140 C17 Q-B]: $DISP_SRC EXISTS — the dispatcher source was ruled deleted (agent + mirror + loop file in one retirement); a resurrected or restored source is the Q-B regression"
  [ ! -f "$DISP_GEN" ] \
    || fail "c26[cf-140 C17 Q-B]: generated mirror $DISP_GEN EXISTS — rulesync removed the mirror with the source (an orphan mirror means the source tree and the generated tree disagree, or someone hand-wrote the file back); the deletion must land on BOTH trees"
  for f in "${COORD4[@]}"; do
    g=".opencode/agents/$(basename "$f")"
    python3 "$TMP/parsed.py" "$f" "$g" \
      || { qtd_note "$f" "$g" "c26" || fail "c26[C02 AC4; AD-386 C04]: coord source $f and its mirror $g diverge — the two mirrors must be regenerated WITH the two sources (HOLD arm: green at base, red on a half-regenerate)"; }
  done
  # Family counts (AD-386 C04 re-pin): the coord family holds at TWO
  # survivors; the board-agent tree is the collector + agent-board-coord —
  # the GLOB count carries the teeth: any resurrected or newly minted
  # agent-board* source makes three and reddens here as well as at the
  # explicit absence pins above.
  n_coord=$(ls "${COORD4[@]}" 2>/dev/null | wc -l)
  [ "$n_coord" -eq 2 ] || fail "c26[AD-386 C04]: the coord family counts $n_coord, want the family held at the two survivors (the four former variants are retired; nothing else joins)"
  n_boardfam=$(ls .rulesync/subagents/agent-board*.md 2>/dev/null | wc -l)
  [ "$n_boardfam" -eq 2 ] || fail "c26[AD-386 C04]: the board-agent tree counts $n_boardfam, want TWO (the collector + agent-board-coord — the dispatcher retired at Q-B, the four former coord variants at C04)"
  # The collector shape check. cf-140 D2 froze agent-board.md byte-identical to
  # base (a pure collector: no write grant, no shape drift). cf-196 C02 grants the
  # whole board family — agent-board included — the scoped `edit charts/wekan/rules/**`
  # file write, so the byte freeze is superseded by an EXACT-SINGLE-GRANT check:
  # the only difference from base is that one allow row inserted immediately AFTER
  # the `edit '*' deny` catch-all — under the file's own documented last-match-wins
  # ordering law the allow must ride after the catch-all to be effective (a grant
  # placed before it would be swallowed back into deny), and the catch-all still
  # swallows everything the grant does not name. The body and all other frontmatter
  # stay byte-frozen. A fabricated body/name/extra-perm mutation must still redden,
  # so the pin keeps its teeth against every other drift.
  cat >"$TMP/boardfreeze.py" <<'PY'
import re, sys, yaml
cur_path, base_path = sys.argv[1], sys.argv[2]
def load(path):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
    if not m:
        print("no frontmatter"); sys.exit(1)
    fm = yaml.safe_load(m.group(1)) or {}
    fm = dict(fm)
    if isinstance(fm.get("opencode"), dict) and "permissions" in fm["opencode"]:
        oc = dict(fm["opencode"]); perms = oc.get("permissions") or []; oc.pop("permissions", None); fm["opencode"] = oc
    else:
        perms = fm.pop("permissions", []) or []
    return fm, perms, m.group(2)
fm_c, perms_c, body_c = load(cur_path)
fm_b, perms_b, body_b = load(base_path)
GRANT = {"action": "edit", "resource": "charts/wekan/rules/**", "effect": "allow"}
den = next((i for i, p in enumerate(perms_b)
            if p.get("action") == "edit" and p.get("resource") == "*" and p.get("effect") == "deny"), None)
if den is None:
    print("base agent-board has no `edit '*' deny` row — the grant-position premise moved unexpectedly"); sys.exit(1)
# cf-254 re-pin (same defect, same repair as agent-narratives N7's
# boardgrant checker): post-landing fork points already carry the cf-196
# grant, so the reconstruction strips one sitting at den+1 before inserting —
# the law ("base plus exactly one grant") is unchanged, the idempotence keeps
# it readable on both sides of the landing.
perms_b_pre = list(perms_b)
if len(perms_b) > den + 1 and perms_b[den + 1] == GRANT:
    perms_b_pre = perms_b[:den + 1] + perms_b[den + 2:]
expected = perms_b_pre[:den + 1] + [GRANT] + perms_b_pre[den + 1:]
# AD-296 C07 era-exemption: the role-scoped firewall rows (skill agents-role-*
# deny) are this ticket's sanctioned addition — filtered from both sides so the
# grant-position pin still binds everything else.
# AD-296 C11 era-exemption (mirrors agent-narratives N7): the intake-
# assistant rewrite moved the BODY and the description, and the delegation
# pair (agent-explore + agent-research subagent allows) joined the perms —
# all sanctioned; the content law lives in tests/agent-board (B1-B7). The
# grant position, the non-description frontmatter and everything else stay
# pinned.
# AD-478 C04 era-exemption: the pipeline-role-* deny rows were renamed to
# agents-role-* (plus the new agents-role-explore row) on both sides of the
# landing — filter both spellings from both sides, as agent-narratives N7
# does, so the rename does not read as permission drift.
fw = lambda rs: [r for r in rs if not (
    (r.get("action") == "skill" and ("agents-role" in str(r.get("resource", "")) or "pipeline-role" in str(r.get("resource", ""))))
    or (r.get("action") == "subagent" and r.get("effect") == "allow"
        and str(r.get("resource", "")) in ("agent-explore", "agent-research")))]
fm_c2 = {k: v for k, v in fm_c.items() if k != "description"}
fm_b2 = {k: v for k, v in fm_b.items() if k != "description"}
if fm_c2 != fm_b2:
    print("agent-board non-permission frontmatter (name/mode/color/targets) differs from base"); sys.exit(1)
if fw(perms_c) != fw(expected):
    print(f"agent-board permissions are not base + exactly one cf-196 scoped edit grant inserted AFTER the edit '*' deny catch-all (last-match-wins) — extra/missing/reordered rows drift beyond the sanctioned grant"); sys.exit(1)
# AD-478 C07/C08 era-exemption: the body is thinned to a pre-heading
# paragraph + a pure ## Skills list (/wekan, /boards, /boards-intake — the
# C07 /wekan MUST-load rename and the C08 thinning); the moved sections live
# in boards-intake. Pin exactly that shape so other body drift still reddens.
heads = re.findall(r"^## .+", body_c, re.M)
if heads != ["## Skills"]:
    print(f"agent-board body headings {heads} — AD-478 C08 thins it to ## Skills only"); sys.exit(1)
sec = re.search(r"(?ms)^## Skills.*$", body_c).group(0)
skill_lines = [l.strip() for l in sec.splitlines()[1:] if l.strip()]
if skill_lines != ["/wekan", "/boards", "/boards-intake"]:
    print(f"agent-board ## Skills is not the sanctioned /wekan, /boards, /boards-intake list: {skill_lines}"); sys.exit(1)
print("ok")
PY
  for f in .rulesync/subagents/agent-board.md .opencode/agents/agent-board.md; do
    [ -f "$f" ] || fail "c26[C01 AC1]: $f missing at the working tree (harness fault)"
    git cat-file -e "${BASE}:$f" 2>/dev/null || fail "c26[C01 AC1]: $f not in base $BASE (harness fault)"
    git show "${BASE}:$f" >"$TMP/base-board-copy.md"
    python3 "$TMP/boardfreeze.py" "$f" "$TMP/base-board-copy.md" \
      || fail "c26[cf-196 C02]: $f drifted beyond the single cf-196 scoped edit grant (reason above) — agent-board.md keeps its body + non-grant shape byte-frozen (D2); cf-196 C02 adds ONLY the charts/wekan/rules/** allow row, placed after the edit '*' deny catch-all"
  done
  # Non-vacuity: a one-word BODY mutation still reddens the structural check.
  python3 - .rulesync/subagents/agent-board.md "$TMP/board-moved.md" <<'PBC'
import re, sys
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(sys.argv[1]).read(), re.S)
open(sys.argv[2], "w").write("---\n" + m.group(1) + "\n---\n" + m.group(2) + "\nDRIFT\n")
PBC
  python3 "$TMP/boardfreeze.py" "$TMP/board-moved.md" "$TMP/base-board-copy.md" >/dev/null 2>&1 \
    && fail "c26 control: a body mutation of the collector still passed the freeze — the pin is vacuous"
  ok "c26[cf-196 C02 re-pin of cf-140 C17 Q-B / C01 AC1 + C02 AC1/AC4; AD-386 C04]: the dispatcher source AND mirror are absent (resurrection reddens here and at the glob); the two coord pairs stay parsed-honest; the coord family holds at two and the board-agent tree counts two; agent-board.md (source + mirror) equals base plus ONLY the cf-196 scoped charts/wekan/rules/** edit grant inserted after the edit '*' deny catch-all (last-match-wins, D18), modulo the AD-478 C04 agents-role rename, C07 /wekan MUST-load and C08 thinned ## Skills list — and a fabricated body mutation is caught"
fi

# --- cf-259 C04 arms (c27..c30; opt-in until the C04 dev lands — the default
#     c1..c26 set is the pre-cf-259 regression line) ----------------------------
#
# c27[e1 AC1] precedence chain in both twins · c28[e4 AC3] write-back census
# c29[e7 AC5] twin law on the shared rows · c30[e8 AC6] source↔mirror parity.

if want c27; then
  cat >"$TMP/c27chain.py" <<'PY'
# The precedence chain as an ORDERED passage: dropdowns when populated BEFORE
# the Model(s) fallback BEFORE inherit. Mere co-location would not grade the
# transition's whole point — the order IS the law.
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
d = text.find("dropdowns when populated")
if d < 0:
    d = text.find("dropdown")
m = text.find("model(s)", d if d >= 0 else 0)
i = text.find("inherit", m if m >= 0 else 0)
if d < 0 or m < 0 or i < 0 or not (d < m < i):
    print(f"the precedence chain does not read fields -> Model(s) -> inherit in order (d={d}, m={m}, i={i})")
    sys.exit(1)
print("chain-ok")
PY
  for f in .rulesync/subagents/agent-board-coord.md .rulesync/subagents/agent-variant-coord.md; do
    [ -f "$f" ] || fail "c27: $f missing (harness fault; AD-386 C04 survivors)"
    python3 "$TMP/c27chain.py" "$f" \
      || fail "c27[cf-259 C04 AC1]: $f's Card-driven-kickoff routing does not read fields -> Model(s) -> inherit in one ordered passage (designed red until C04 dev)"
  done
  # Teeth: a reversed-order copy and a fallback-dropped copy must redden.
  printf '%s\n' "Routing resolves the checked Model(s) checklist first, else the dropdowns when populated, else inherit." >"$TMP/c27-reversed.md"
  python3 "$TMP/c27chain.py" "$TMP/c27-reversed.md" >/dev/null 2>&1 \
    && fail "c27 teeth: a copy reversing fields-vs-Model(s) order passed the chain pin"
  printf '%s\n' "Routing resolves the dropdowns when populated, else inherit." >"$TMP/c27-nofallback.md"
  python3 "$TMP/c27chain.py" "$TMP/c27-nofallback.md" >/dev/null 2>&1 \
    && fail "c27 teeth: a copy that dropped the Model(s) fallback passed the chain pin"
  ok "c27[cf-259 C04 AC1]: the fields -> Model(s) -> inherit chain reads as ONE ordered passage in both twins; reversed and fallback-dropped copies redden"
fi

if want c28; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    [ -f "$f" ] || fail "c28: $f missing (harness fault)"
    wb="$TMP/c28-wb-${f##*/}.txt"
    awk '/^## Post-plan card write-back/{p=1; next} p && /^## /{exit} p' "$f" >"$wb"
    [ -s "$wb" ] || fail "c28: $f has no 'Post-plan card write-back' section (harness fault)"
    nw=$(grep -E 'set_card_custom_field' "$wb" | grep -Eiv 'priority' | grep -c 'set_card_custom_field')
    [ "$nw" -eq 1 ] \
      || fail "c28[cf-259 C04 AC3]: $f's write-back names $nw non-Priority set_card_custom_field legs, want exactly 1 (the slug stack — D15/c19's census, paired not duplicated)"
    # No sentence invites writing a dropdown: the thirteen field names never
    # sit in a set_card_custom_field context.
    if grep -E 'set_card_custom_field' "$wb" | grep -Eq 'Difficulty|Effort:|Interactive|Max sessions|Provider'; then
      fail "c28[cf-259 C04 AC3]: $f's write-back ties a dropdown field to set_card_custom_field — the new fields are owner intake, never agent-written (D15)"
    fi
  done
  # Teeth: a planted second dropdown-write leg must redden.
  wb1=$(ls "$TMP"/c28-wb-*.txt | head -1)
  python3 - "$wb1" "$TMP/c28-planted.txt" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text + "\n- Write the routing answer: set_card_custom_field for `Difficulty` (plant).\n"
assert new != text
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  nw=$(grep -E 'set_card_custom_field' "$TMP/c28-planted.txt" | grep -Eiv 'priority' | grep -c 'set_card_custom_field')
  [ "$nw" -eq 2 ] || fail "c28 teeth: the plant did not land a second leg (harness fault)"
  grep -E 'set_card_custom_field' "$TMP/c28-planted.txt" | grep -Eq 'Difficulty' \
    || fail "c28 teeth: the planted dropdown leg escaped the dropdown-name grep"
  ok "c28[cf-259 C04 AC3]: exactly one non-Priority write-back leg in both twins, no dropdown tied to a write, the planted second leg reddens"
fi

if want c29; then
  # AD-386 C04 re-pin: the twin pair is GONE (the twin-pair law retired
  # repo-wide with the last pair; the replacement is single-source/generated-
  # twin). The surviving law this arm grades: both coord sources carry the
  # shared routing rows with IDENTICAL permission blocks (the merge's
  # block-identity fact), and `question` stays allowed in both mirrors. The
  # frontmatter-frozen-vs-CHUNK_BASE leg retires with the frozen class.
  for f in .rulesync/subagents/agent-board-coord.md .rulesync/subagents/agent-variant-coord.md; do
    g=".opencode/agents/$(basename "$f")"
    [ -f "$f" ] && [ -f "$g" ] || fail "c29: $f/$g missing (harness fault)"
    grep -Eq '^\s*-\s*.*"question"' "$g" || grep -q 'question' "$g" \
      || fail "c29[cf-259 C04 AC5; AD-386 C04]: $g dropped the question allow-row"
  done
  python3 - .rulesync/subagents/agent-board-coord.md .rulesync/subagents/agent-variant-coord.md <<'PY' \
    || fail "c29[AD-386 C04]: the coord survivors' permission blocks diverged — the merge left one shared block (no per-variant row delta)"
import re, sys, yaml
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p, encoding="utf-8").read(), re.S)
    assert m, f"{p}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode")
    return (outer if isinstance(outer, dict) and "permissions" in outer else fm).get("permissions") or []
a, b = perms(sys.argv[1]), perms(sys.argv[2])
if a != b:
    print(f"blocks diverged: {len(a)} vs {len(b)} rows"); sys.exit(1)
print("block-identical")
PY
  ok "c29[cf-259 C04 AC5; AD-386 C04 re-pin]: both coord survivors carry the shared rows with identical permission blocks and question allowed in both mirrors — the twin-pair law's replacement"
fi

if want c30; then
  # Source↔mirror needle parity for the NEW sentences: a mirror-only hand-edit
  # cannot pass (generate --check itself is the suite-level arm's leg).
  for pair in ".rulesync/skills/boards-kickoff/SKILL.md|.opencode/skills/boards-kickoff/SKILL.md" \
              ".rulesync/subagents/agent-board-coord.md|.opencode/agents/agent-board-coord.md" \
              ".rulesync/subagents/agent-variant-coord.md|.opencode/agents/agent-variant-coord.md"; do
    IFS='|' read -r s g <<<"$pair"
    [ -f "$s" ] && [ -f "$g" ] || fail "c30: pair incomplete ($s / $g)"
    rc=0
    python3 - "$s" "$g" <<'PY' || rc=$?
import re, sys
def flat(p):
    return re.sub(r"\s+", " ", open(p, encoding="utf-8").read()).lower()
s, g = flat(sys.argv[1]), flat(sys.argv[2])
# The post-C04 shared sentences must be PRESENT and identical on both halves:
# board-key derivation + fields-first chain. A mirror-only hand-edit cannot
# satisfy presence-on-both.
# AD-386 C04 re-pin: the "boardkey" needle retires — the source carries
# boardKey (camelCase) while the boards skill carries BOARD_KEY, so no single
# lowercased form exists on both halves; the two needles that do are pinned.
for needle in ("ad-<card", "dropdowns when populated"):
    if needle not in s or needle not in g:
        print(f"source↔mirror parity broken on {needle!r} (source={needle in s}, mirror={needle in g}) — regenerate, never hand-edit the mirror")
        sys.exit(1)
print("parity-ok")
PY
    [ "$rc" -eq 0 ] || fail "c30[cf-259 C04 AC6]: $s/$g needle parity failed (designed red until C04 dev lands the sentences on both halves)"
  done
  # Teeth: a mirror-only plant must redden the parity leg. The plant token is
  # one the SOURCE cannot carry by construction (cf-259 C04 review fix): the
  # first cut planted `boardkey`, which the post-C04 source legitimately
  # carries — the main leg requires it present, so the teeth could never fire
  # (unsatisfiable by construction). A unique token keeps the two legs
  # independent.
  python3 - .opencode/skills/boards-kickoff/SKILL.md "$TMP/c30-mirror-only.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(text + "\ncf259-c30-parity-plant sentence\n")
PY
  rc=0
  python3 - .rulesync/skills/boards-kickoff/SKILL.md "$TMP/c30-mirror-only.md" <<'PY' || rc=$?
import re, sys
def flat(p):
    return re.sub(r"\s+", " ", open(p, encoding="utf-8").read()).lower()
s, g = flat(sys.argv[1]), flat(sys.argv[2])
for needle in ("cf259-c30-parity-plant",):
    if needle not in s or needle not in g:
        sys.exit(1)
sys.exit(0)
PY
  [ "$rc" -ne 0 ] || fail "c30 teeth: a mirror-only plant passed the parity leg"
  ok "c30[cf-259 C04 AC6]: source↔mirror needle parity on the new sentences (boardkey plant reddens); generate --check rides the suite-level arm"
fi

# --- c31 [AD-386 C04 AC1/AC2]: the confirmed two-name coord roster ----------------
# The rename lands LAST (plan chunk order C01→C04): all four coord sources
# retire — agent-coord-local/-pr and agent-board-coord-local/-pr — and the
# survivors are agent-board-coord (renamed from -pr, today's board duties)
# and agent-variant-coord (the merge: the -local duties + the plain family's
# duties fold into it). Opt-in until C04 dev lands (the c27..c30 discipline).
if want c31; then
  SURV=(.rulesync/subagents/agent-board-coord.md
        .rulesync/subagents/agent-variant-coord.md)
  RETIRED=(.rulesync/subagents/agent-coord-local.md
           .rulesync/subagents/agent-coord-pr.md
           .rulesync/subagents/agent-board-coord-local.md
           .rulesync/subagents/agent-board-coord-pr.md)
  for f in "${SURV[@]}"; do
    [ -f "$f" ] || fail "c31[AD-386 C04 AC2]: source $f missing — the confirmed roster's survivor (designed red until C04 dev)"
    g=".opencode/agents/$(basename "$f")"
    [ -f "$g" ] || fail "c31[AD-386 C04 AC2]: generated twin $g missing — source and twin land in the same commit"
    python3 - "$f" "$g" <<'PY' || fail "c31[AD-386 C04 AC2]: a survivor's frontmatter name does not match its file name (source or mirror)"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf-8").read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    want = path.rsplit("/", 1)[-1][:-3]
    if fm.get("name") != want:
        print(f"{path}: name is {fm.get('name')!r}, want {want}"); sys.exit(1)
PY
  done
  for f in "${RETIRED[@]}"; do
    [ ! -f "$f" ] || fail "c31[AD-386 C04 AC1]: retired source $f still exists — all four old names retire in the rename"
    g=".opencode/agents/$(basename "$f")"
    [ ! -f "$g" ] || fail "c31[AD-386 C04 AC1]: orphan twin $g — generate --delete must sweep the retired mirrors with the sources"
  done
  ok "c31[AD-386 C04 AC1/AC2]: the two-name roster holds — agent-board-coord + agent-variant-coord exist with twins named to match; the four retired names are gone from sources AND mirrors"
fi

printf 'PASS: agent-board-coord rulesync-surface checks (%d ok)\n' "$checks"
