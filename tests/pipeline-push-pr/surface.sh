#!/usr/bin/env bash
# pipeline-push-pr hidden-contract-skill surface suite (2026/2026-10-cf-58-feat-
# standalone-agent-merge, C01).
#
# Pins chunks/C01.md: the single authority for "push work to be built and
# tested remotely" exists as a hidden contract skill (source + generated
# mirror), carries the five fixed contracts + the Deploy-stage hook, and is
# not yet referenced by any subagent (the wiring is C02/C03). Contract
# wording is dev's; the needle sets below are the contracts C01 pins.
#
# AC trace: P1[AC1-existence] P2[AC1-frontmatter] P3[AC3-contracts]
# P4[AC4-no-refs-yet / C02-flip] P5[AC2-mirror-integrity] P6[AC2-regen];
# cf-90 C05 joins: P7[AC1 — the single-authority -pr testing flow section:
# both trigger shapes, draft guard, skip-testing, kopia restore,
# LAB_TEST_USER/LAB_TEST_PASSWORD, L7-L12 ledger pointers, playwright
# fallback, container testing/ shape, docker-build routing, the assumed-
# in-place sentence] P8[AC2 — the three -pr surfaces cite, trigger vocabulary
# stays single-authority] P9[AC4 — touched agent frontmatter parses].
#
# cf-90 red posture: P7/P8 were the DESIGNED RED until C05 landed (they are
# green since); the draft-unit arm was re-pinned in the post-research drift
# fix round (2026-10-31, DECISIONS final entry — GitHub runs pull_request
# workflows on draft PRs; unit tier rides plain on: pull_request default
# types, the on: push reading VOID). P9 is a green HOLD guard; P1-P6 keep
# their prior posture. The section names infrastructure the ledger cards
# L7-L12 IMPLEMENT — nothing here checks CI, playwright, kopia or env
# plumbing (plan Out of scope).
#
# Red posture (base: the cf-58 ticket base, arm-B discipline per the sibling
# suites — historical arm A=081b57889 / arm B refs stay documented there;
# this ticket's surfaces are all NEW, so every P check is a plain tree check):
# P1-P3,P5 red before C01 lands (skill files absent — the red names the
# missing file/contract, never a harness fault); P4 expects no AGENT-*
# (agent-*.md — the pipeline family whose wiring C02/C03 own) references
# pre-C02 and ADMITS the standalone dev-pr.md reference from C04 on: C04's
# Tasks and tests/standalone-agents/surface.sh S2/S3 mandate and guard it
# (dev.md/dev-local.md stay forbidden there), so the C01-era all-subagents
# grep was mutually unsatisfiable — validation-at-fault re-pin, 2026-10-27,
# user-approved. P4 flips to the C02 wiring pin once agent-dev-pr.md exists;
# P6 HOLD posture (generator honesty of the committed tree).
#
# Offline-deterministic: no server, no session; the generator arm runs the
# rulesync PATH/npx ladder and skip-warns where unresolvable (c7/t14 precedent).
#
# Usage:
#   bash tests/pipeline-push-pr/surface.sh            # P1..P11
#   bash tests/pipeline-push-pr/surface.sh P1 P11     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/skills/pipeline-push-pr/SKILL.md"
GEN=".opencode/skills/pipeline-push-pr/SKILL.md"
DEVPR=".rulesync/subagents/agent-deploy.md"  # AD-296 C03: the push carrier

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/push-pr-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 14); do WANT["p$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^p([1-9]|1[0-4])$ ]] || fail "unknown check id '$a' (expected P1..P14)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers ------------------------------------------------------------

cat >"$TMP/win.py" <<'PY'
# Co-location window (rulesync-surface.sh convention): the needles must read
# as one passage — a contract sentence — not as scattered file-wide hits.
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
        print(f'missing needle: {n}')
        sys.exit(1)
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
    print(f'no window of {span} chars covers all needles (min span {best})')
    sys.exit(1)
PY

cat >"$TMP/fm.py" <<'PY'
# AC1: the hidden-contract frontmatter shape, parsed (rulesync re-serializes
# bytes, so the mirror is checked parsed-equal, not byte-equal — same
# convention as tests/agent-perms/surface.sh A5's dict compare).
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
errs = []
if fm.get("name") != "pipeline-push-pr":
    errs.append(f"name is {fm.get('name')!r}")
d = str(fm.get("description") or "")
if not d.endswith("MUST-loaded by the `-pr` agent variants; never auto-selected."):
    errs.append("description does not end with the MUST-load/never-auto-select tail")
if fm.get("targets") != ["*"]:
    errs.append(f"targets is {fm.get('targets')!r}, want ['*']")
if fm.get("disable-model-invocation") is not True:
    errs.append("disable-model-invocation is not true")
if (fm.get("metadata") or {}).get("opencode/autoinvoke") != "false":
    errs.append("metadata opencode/autoinvoke is not the string false")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY

cat >"$TMP/pairsync.py" <<'PY'
# Source<->mirror honesty for a skill pair: bodies equal once frontmatter and
# surrounding blank space are stripped; the meaningful frontmatter fields
# equal once parsed (folded descriptions parse to the same string at any wrap
# width). A hand-edited mirror or an un-regenerated source lands here.
import re, sys, yaml
src, gen = sys.argv[1], sys.argv[2]

def parts(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    assert m, f"{path}: no parsable frontmatter"
    return yaml.safe_load(m.group(1)), m.group(2).strip("\n") + "\n"

f1, b1 = parts(src)
f2, b2 = parts(gen)
n = lambda f: {k: f.get(k) for k in ("name", "description", "metadata", "disable-model-invocation")}
if b1 != b2:
    print("body drift between source and generated mirror"); sys.exit(1)
if n(f1) != n(f2):
    print("frontmatter drift between source and generated mirror"); sys.exit(1)
PY

# --- P1: skill source + generated mirror exist ---------------------------------
if want p1; then
  [ -f "$SRC" ] || fail "P1[AC1]: $SRC does not exist (red before C01 — the skill is the C02/C03 name to reference)"
  [ -f "$GEN" ] || fail "P1[AC1]: generated mirror $GEN does not exist (red before C01 — sources + generated land together)"
  ok "P1[AC1]: source and generated mirror of pipeline-push-pr exist"
fi

# --- P2: hidden-skill frontmatter shape (AC1) ----------------------------------
if want p2; then
  [ -f "$SRC" ] || fail "P2[AC1]: $SRC missing — frontmatter cannot be checked (red before C01)"
  python3 "$TMP/fm.py" "$SRC" \
    || fail "P2[AC1]: $SRC frontmatter is not the hidden-contract shape (name / MUST-load description tail / targets ['*'] / disable-model-invocation true / opencode/autoinvoke 'false' — the pipeline-gates + pipeline-kickoff contract)"
  ok "P2[AC1]: source frontmatter parses as the hidden contract-skill shape"
fi

# --- P3: the five contracts + Deploy hook, source AND mirror (AC3) -------------
# The five fixed contracts + the Deploy-stage hook, as co-location windows run
# identically against source and mirror (AC3). Wording is dev's; the needles
# are the contracts C01's Tasks pin.
contract() { # label, ci(1|0), span, file, needles...
  local label="$1" ci="$2" span="$3" f="$4"; shift 4
  if [ "$ci" = "1" ]; then
    python3 "$TMP/win.py" --ci "$f" "$span" "$@" \
      || fail "P3[AC3]: $f does not carry the '$label' contract as one passage (red before C01 — the contracts are fixed, the wording is dev's)"
  else
    python3 "$TMP/win.py" "$f" "$span" "$@" \
      || fail "P3[AC3]: $f does not carry the '$label' contract as one passage (red before C01 — the contracts are fixed, the wording is dev's)"
  fi
}
if want p3; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "P3[AC3]: $f missing (red before C01)"
    # 1. Applies-to — the push-capable survivors named; a loader outside the
    # set is drift (AD-386 C04: the two coord survivors + agent-deploy).
    # cf-106 C04 AC5 grows the governed set with the standalone code-pr twin:
    # the contract is the single push authority, so an agent that can push has
    # to sit inside it (red until C04 edits the skill on both trees).
    # AD-386 C04: the applies-to passage names the two coord survivors.
    contract applies-to 0 400 "$f" 'agent-variant-coord' 'agent-board-coord' 'agent-deploy'
    contract drift-stop 1 300 "$f" 'drift' 'stop'
    # 2. Push rules — the AGENTS.md hard-rule citations + the standing-request basis.
    contract push-rules 1 900 "$f" 'AGENTS.md' 'main' 'force-push' 'self-remediat' 'human-owned'
    contract standing-request 1 400 "$f" 'user request' 'branch'
    grep -qF 'never a refspec' "$f" || grep -qF 'HEAD:main' "$f" \
      || fail "P3[AC3]: $f never cites the refspec-updating-main hard rule ('never a refspec that updates main' / the HEAD:main form) — one of the pinned AGENTS.md citations (red before C01)"
    # 3. What a push triggers — CI facts, and push is build+test, not deploy.
    # cf-254 re-pin (2026-12-12): the cf-251-era passage widened the needles'
    # minimum span to 636 (measured at main@75c82a35, both homes) — the
    # co-location law holds, the window follows the landed prose per this
    # repo's minima precedent (boards-deps C11 note), needles unchanged.
    contract ci-on-push 1 700 "$f" 'aislop ci --changes' 'docker-build' 'build-charts.yaml'
    contract build-not-deploy 1 300 "$f" 'build' 'deploy'
    contract argocd-after-merge 1 300 "$f" 'ArgoCD' 'merge'
    # 4. PR creation — gh when authenticated, else the compare URL, never a claim of a PR that was not created.
    contract pr-create 1 400 "$f" 'gh pr create' 'compare/main'
    contract pr-honesty 1 300 "$f" 'not created'
    # 5. Verify after push — ls-remote + RESULT reporting; a failed push is reported, never force-retried.
    contract verify-push 1 400 "$f" 'git ls-remote' 'RESULT'
    contract no-force-retry 1 300 "$f" 'force' 'retr'
    # 6. Deploy stage hook (C05 pairing) — push/PR is the Deploy action; -local answers "ready — commits local".
    contract deploy-hook 1 400 "$f" 'Deploy' 'ready — commits local'
    contract deploy-local-stop 1 300 "$f" 'local' 'stop'
  done
  ok "P3[AC3]: all five contracts + the Deploy hook read as passages in source AND mirror (applies-to, push rules with the AGENTS.md citations, CI-on-push facts, PR-creation fallback, verify-after-push, Deploy stage hook)"
fi

# --- P4: AC4 no AGENT-* references yet, flipping to the C02 wiring pin ---------
if want p4; then
  if [ ! -f "$DEVPR" ]; then
    refs=$(grep -ln 'pipeline-push-pr' .rulesync/subagents/agent-*.md 2>/dev/null || true)
    [ -z "$refs" ] || fail "P4[AC4]: pipeline-family subagents reference the skill before C02 ($refs) — C01 ends with the agent-*.md grep empty (dangling reference)"
    ok "P4[AC4]: no agent-*.md references pipeline-push-pr yet (C01 posture; the standalone dev-pr.md reference is C04's mandate, pinned by tests/standalone-agents — validation-at-fault re-pin 2026-10-27)"
  else
    grep -qE '^[[:space:]]*/pipeline-push-pr[[:space:]]*$' "$DEVPR" \
      || fail "P4[C02-flip]: $DEVPR exists but does not MUST-load /pipeline-push-pr (C02 AC4)"
    ok "P4[C03-flip]: post-C03 — agent-deploy carries the /pipeline-push-pr MUST-load"
  fi
fi

# --- P5: mirror integrity — parsed, not bytes (AC2) ----------------------------
if want p5; then
  [ -f "$SRC" ] && [ -f "$GEN" ] || fail "P5[AC2]: pair incomplete (red before C01)"
  python3 "$TMP/pairsync.py" "$SRC" "$GEN" \
    || fail "P5[AC2]: $SRC and $GEN are not honest source/mirror copies (red before C01; after, a drifted mirror means a hand-edit or a missing regenerate)"
  ok "P5[AC2]: source and generated mirror agree (body equal, meaningful frontmatter fields parsed-equal)"
fi

# --- P6: regeneration contract (AC2) --------------------------------------------
if want p6; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "P6: rulesync not resolvable here (PATH or npx cache) — generate --check + no-op gate skipped with warning (c7/t14 precedent)"
    ok "P6[AC2-regen]: generator gate skipped with warning"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "P6[AC2]: rulesync generate --check is not clean — committed generated surfaces are stale against the sources"; }
    timeout 180 $RS generate >"$TMP/gen.log" 2>&1 || { tail -n 15 "$TMP/gen.log" >&2; fail "P6[AC2]: rulesync generate failed"; }
    snap_before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "P6[AC2]: second rulesync generate failed"
    snap_after=$(git status --porcelain)
    [ "$snap_before" = "$snap_after" ] || fail "P6[AC2]: the second rulesync generate is not a no-op (sources and generated have drifted)"
    ok "P6[AC2]: generate --check clean and the second generate is a no-op (via $RS)"
  fi
fi

# --- P7: cf-90 C05 single-authority -pr testing flow section (AC1) --------------
# GREEN since C05 landed, EXCEPT the draft-unit arm re-pinned in the cf-90
# post-research drift fix: RESEARCH F8's premise was FALSE — GitHub DOES run
# pull_request-triggered workflows on draft PRs (DECISIONS final entry; the
# `draft == false` idiom exists because they run), so the unit tier rides
# plain on: pull_request default types firing DURING draft, and the old
# "must ride on: push" reading is void. Every other needle is a
# plan-Appendix/C05-Task token: the ready-integration trigger mapping, the
# three coverage shapes, the credential env names, the fallback-to-live-
# playwright rule, and the L7-L12 ledger pointers. Mechanics are ASSUMED,
# never implemented here (AC3 fences the diff to text).
# AD-386 C04: the push-capable coord set is the two survivors (both MUST-load
# /pipeline-push-pr — the merged block carries the push duties).
PR_SURF=(
  .rulesync/subagents/agent-deploy.md .opencode/agents/agent-deploy.md
  .rulesync/subagents/agent-variant-coord.md .opencode/agents/agent-variant-coord.md
  .rulesync/subagents/agent-board-coord.md .opencode/agents/agent-board-coord.md
)
if want p7; then
  for f in "$SRC" "$GEN"; do
    grep -qEi '^#{2,4}[[:space:]].*testing flow' "$f" \
      || fail "P7[C05 AC1]: $f has no testing-flow section heading — C05 adds the single-authority '-pr testing flow (assumed)' section (red before C05 dev)"
    python3 "$TMP/win.py" --ci "$f" 1200 'draft' 'on: pull_request' 'default types' \
      || fail "P7[C05 AC1, corrected post-research]: $f never maps the DRAFT/unit tier onto plain on: pull_request default types firing during draft — GitHub runs pull_request workflows on draft PRs (DECISIONS drift fix; the old on: push reading is VOID)"
    python3 "$TMP/win.py" --ci "$f" 1200 'ready_for_review' 'synchronize' \
      || fail "P7[C05 AC1]: $f never states the READY/integration trigger shape (pull_request types ready_for_review + synchronize)"
    grep -qE 'draft == false|!draft|not a draft' "$f" \
      || fail "P7[C05 AC1]: $f lacks the draft-guard on the ready-stage workflow (draft == false / !draft)"
    grep -qiE 'skip.?testing' "$f" \
      || fail "P7[C05 AC1]: the skip-testing annotation (settable in Chart.yaml) is not named — the playwright walker's exclusion switch (ledger L7 defines the exact key)"
    python3 "$TMP/win.py" --ci "$f" 900 'kopia' 'restore' \
      || fail "P7[C05 AC1]: the integration tier never names the kopia backup restore (+ data-presence after login)"
    grep -qF 'LAB_TEST_USER' "$f" && grep -qF 'LAB_TEST_PASSWORD' "$f" \
      || fail "P7[C05 AC1]: the single shared dev/test account env names ($LAB_TEST_USER/$LAB_TEST_PASSWORD) are absent"
    grep -qE 'L7' "$f" && grep -qE 'L8' "$f" && grep -qE 'L9' "$f" && grep -qE 'L1[0-2]' "$f" \
      || fail "P7[C05 AC1]: the section does not point every mechanic at its ledger card (L7-L12 numbering per the plan appendix)"
    python3 "$TMP/win.py" --ci "$f" 1500 'playwright' 'reachable' \
      || fail "P7[C05 AC1]: the no-tests-yet rule is missing — prefer live playwright-MCP actions when the app is reachable, else write tests from research"
    python3 "$TMP/win.py" --ci "$f" 600 'app-template' 'testing/' \
      || fail "P7[C05 AC1]: the containers coverage shape (each container's testing/ values.yaml app-template defines the run) is absent"
    grep -qiE 'build-containers' "$f" \
      || fail "P7[C05 AC1]: container builds are not routed to the forge build-containers.yaml (C15 pin 5 re-needle; PR = pr-<branch>-<sha> to the instance registry only; merge = calendar yy.mm.N + rolling tags to both registries)"
    python3 "$TMP/win.py" --ci "$f" 1200 'assumed' 'follow-up' \
      || fail "P7[C05 AC1]: the closing posture sentence is absent — mechanics SHIP UNDER the follow-up cards; this section is the contract ASSUMING them in place"
  done
  ok "P7[C05 AC1]: the single-authority section carries both trigger shapes, the draft guard, skip-testing, kopia restore, the env-credential names, L7-L12 pointers, the playwright fallback, the container shape, the forge build-containers routing and the assumed-in-place sentence — source AND mirror"
fi

# --- P8: the three -pr surfaces CITE the section, never restate (AC2) -----------
if want p8; then
  for f in "${PR_SURF[@]}"; do
    python3 "$TMP/win.py" --ci "$f" 600 'tier' 'pipeline-push-pr' \
      || fail "P8[C05 AC2]: $f has no testing-tier paragraph citing pipeline-push-pr (red before C05 dev)"
  done
  # single-authority grep: the ready-stage trigger vocabulary lives in the
  # push-pr SKILL pair ONLY (C05 Tests' words) — not copied into bodies.
  copies=$(grep -rln 'ready_for_review' .rulesync .opencode 2>/dev/null \
           | grep -v -x -e "$SRC" -e "$GEN" || true)
  [ -z "$copies" ] || { printf '%s\n' "$copies" >&2; fail "P8[C05 AC2/Tests]: the ready_for_review trigger phrase leaked outside the pipeline-push-pr pair above — the mechanics live in ONE file; agents cite it"; }
  ok "P8[C05 AC2]: all six -pr surfaces cite the section; the trigger vocabulary stays single-authority"
fi

# --- P9: touched agent frontmatter parses, descriptions non-empty (AC4) --------
if want p9; then
  for f in "${PR_SURF[@]}"; do
    python3 - "$f" <<'PY' || fail "P9[C05 AC4]: $f frontmatter broke or its description went empty"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
assert m, "no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
assert (fm.get("description") or "").strip(), "empty description"
PY
  done
  ok "P9[C05 AC4]: the three -pr agents (sources + mirrors) parse with non-empty descriptions"
fi

# --- P10: cf-106 C04 AC5 + AD-296 C02 — the governed set across the collapse --
# Era-gated on the standalone twin: while code-pr.md exists the cf-106 pin
# holds (the twin loads the contract, the plain variant stays out). Once
# AD-296 C02's collapse retires it, the standalone pair (dev/admin) carries
# push at ASK — outside the contract — and the Applies-to rewrite is C03's
# (the coord/deploy roster half), so this arm pins the pair's posture, not the
# skill's prose.
if want p10; then
  if [ -f .rulesync/subagents/code-pr.md ]; then
    for f in "$SRC" "$GEN"; do
      grep -qF 'code-pr' "$f" \
        || fail "P10[cf-106 C04 AC5]: $f never names code-pr in its Applies-to — the contract is the single push authority, so the twin C04 creates has to be governed by it (red before C04 edits the skill on both trees)"
    done
    grep -qE '^[[:space:]]*/pipeline-push-pr[[:space:]]*$' .rulesync/subagents/code.md \
      && fail "P10[cf-106 C04 AC5]: .rulesync/subagents/code.md (the commit-only variant) MUST-loads the push contract — a plain/-local loader is the drift this skill's own rule names"
    grep -qE '^[[:space:]]*/pipeline-push-pr[[:space:]]*$' .rulesync/subagents/code-pr.md \
      || fail "P10[cf-106 C04 AC5]: code-pr.md exists but does not MUST-load /pipeline-push-pr — a push-capable agent outside the contract (HOLD once the twin lands)"
    ok "P10[cf-106 C04 AC5]: Applies-to names code-pr on source and mirror, the plain code variant stays outside the governed set, and the code-pr twin MUST-loads the push contract"
  else
    for cls in dev admin; do
      [ -f ".rulesync/subagents/$cls.md" ] \
        || fail "P10[AD-296 C02]: .rulesync/subagents/$cls.md missing — the collapse's standalone pair (absence is the red, not a skip)"
      grep -qE '^[[:space:]]*/pipeline-push-pr[[:space:]]*$' ".rulesync/subagents/$cls.md" \
        && fail "P10[AD-296 C02]: .rulesync/subagents/$cls.md MUST-loads /pipeline-push-pr — standalone push is at ask (Q3), never under the contract; the contract's governed set re-forms around agent-deploy in C03"
    done
    ok "P10[AD-296 C02]: the collapsed standalone pair exists and stays outside the push contract (push at ask); the Applies-to rewrite is C03's roster half"
  fi
fi

# --- P11: cf-254 C03 — no release gate on the checked Deployment --------------------
# The owner re-ruling of 2026-12-12 (AD-254 Q1, DECISIONS D12) releases
# create/update/comment on the run's OWN ticket PR to EVERY `-pr` run. This
# leg is the file-wide absence arm the chunk names: the release-scope strings
# that gated the verbs on the checked `Deployment` must be dead in source AND
# mirror (history lines are the two-date USER-OWNED record itself — they cite
# the old scope only inside the supersession sentence). The positive arms
# (two-date passage, retitled section, ordered shape, timeout tail) ride
# tests/cf251-pr-endstate X6 — this file adds the no-gate absence belt plus
# the single-quote census re-run. DESIGNED RED until C03 lands.
if want p11; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "P11[cf-254 C03]: $f missing"
    grep -qF 'released for create/update/comment on `Deployment`-checked `-pr` runs' "$f" \
      && fail "P11[cf-254 C03 AC1]: $f still carries the 2026-12-11 release lead sentence gating the PR verbs on the checked Deployment — widened to every -pr run on 2026-12-12"
    grep -qF 'released to Deployment-checked `-pr` runs for create/update/comment' "$f" \
      && fail "P11[cf-254 C03 AC1]: the frontmatter description of this file still teaches the Deployment-checked release scope — chunk C03 task 1 rewrites it with both ruling dates (released by owner ruling 2026-12-11 and WIDENED to every -pr run by the owner ruling of 2026-12-12, AD-254 Q1, merge never)"
    grep -qF 'except on the `Deployment`-checked `-pr` lane' "$f" \
      && fail "P11[cf-254 C03 AC1]: $f still teaches that Route 2 is held from runs except the Deployment-checked lane — the exception is the whole -pr lane now"
    # Belt: the create call is still quoted exactly once (cf-251 X2 law,
    # re-run here so the C03 reword is checked even on a push-pr-only battery).
    n=$(grep -Ec '^[[:space:]]*curl[^#]*-X POST' "$f" || true)
    [ "$n" = "1" ] || fail "P11[cf-254 C03 AC2]: $f quotes $n curl POST create calls, want exactly 1"
  done
  # Both sanctioned stop messages must still sit in their byte-equal homes —
  # re-run UNCHANGED as the drift belt (this chunk's AC4).
  LEG='card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session.'
  SEC="card-runner: question unanswered >15 min; recorded on the card and posted on the PR with its options and the run's chosen answer; make plan-folder state current, mirror the choice on the card, self-select and continue; the card stays Executing and a user answer still lands as a card change."
  grep -qF "$LEG" "$SRC" || fail "P11[cf-254 C03 AC3]: $SRC lost the legacy stop-cleanly message byte-identical (the timeout section quotes it as the OTHER family's spelling)"
  grep -qF "$SEC" "$SRC" || fail "P11[cf-254 C03 AC3]: $SRC lost the -pr-with-PR second message byte-identical — only the eligibility gate moves, never the spellings"
  ok "P11[cf-254 C03 AC1-AC3]: the Deployment-checked release scope is dead in both homes (three file-wide absence arms), the create call stays quoted exactly once, and BOTH sanctioned messages are byte-untouched — designed red until C03"
fi

# --- P12 [AD-296 C08 AC4]: the PR-body question format — nested options, chosen checked ----
# One checklist item per question, its possible answers as SUB-ITEMS (one box
# per option), the taken answer's box ticked. The flat inline form
# ("options: <a | b | c>" on one line) is the retired shape. The section walk
# is FENCE-AWARE: the skill's own markdown example carries `## Open questions`
# INSIDE a fence, and a naive ^## stop would cut the example off.
cat >"$TMP/p12.py" <<'PY'
import re, sys
def section(text):
    lines = text.split("\n")
    out, on, fence = [], False, False
    for ln in lines:
        if ln.lstrip().startswith("```"):
            fence = not fence
            if on:
                out.append(ln)
            continue
        if not fence:
            if re.match(r"^## PR end state", ln):
                # The fence state is RESET at the heading — an odd ``` count
                # earlier in the file must not invert this section's walk.
                on, fence = True, False
                out.append(ln)
                continue
            if on and re.match(r"^## ", ln):
                break
        if on:
            out.append(ln)
    return "\n".join(out)
text = open(sys.argv[1], encoding="utf8").read()
sec = section(text)
if not sec:
    print("no PR end state section"); sys.exit(1)
errs = []
if not re.search(r"(?i)(sub-item|nested|one box per option)", sec):
    errs.append("no nested-option wording (options ride as sub-items, one box per option)")
if "- [x]" not in sec:
    errs.append("no ticked-box example (the taken answer's box is `- [x]`)")
if re.search(r"options: <[^>]*\|", sec):
    errs.append("the flat inline-options form survived (`options: <a | b | c>` on one line)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
if want p12; then
  python3 "$TMP/p12.py" "$SRC" \
    || fail "P12[AD-296 C08 AC4]: $SRC's PR-end-state blocks do not carry the nested-option format (regression: one item per question, options as sub-items — one box per option — the taken answer's box ticked; the flat inline-options line is the retired shape)"
  # Control: the flat retired shape — the same checker must reject it.
  { printf '## PR end state\n\nThe body ends with two blocks.\n\n```markdown\n## Open questions\n- [ ] <the question> — options: <a | b | c> — taken: <a>\n```\n'; } >"$TMP/p12-flat.md"
  python3 "$TMP/p12.py" "$TMP/p12-flat.md" >/dev/null 2>&1 \
    && fail "P12 control: a flattened inline-options copy still passes — the nested leg is vacuous" \
    || ok "P12 control: the flat inline-options shape reddens the same checker"
  ok "P12[AD-296 C08 AC4]: the PR-body blocks carry the nested-option format (item per question, one box per option, chosen ticked; flat plant rejected)"
fi

# --- P13 [AD-296 C10 AC4]: create-or-update + multi-PR tolerance (Q10) ----------------------
# The creation contract gains the deciding read (list the branch's open PRs by
# head BEFORE the POST; PATCH the body/title when one exists, POST only when
# none does), at most one open PR per branch, and the multi-PR truth: a run may
# end with several PRs on several branches, each enumerated by head at close-out
# — never collapsed to "the PR".
if want p13; then
  python3 - "$SRC" <<'PY' || fail "P13[AD-296 C10 AC4]: $SRC's creation contract is not create-or-update with multi-PR tolerance (regression: the branch's open PR is READ by head before any POST, PATCH-when-one-exists / POST-only-when-none, at most one open PR per branch, the close-out enumerates every PR of the run by head — Q10: a run may end with more than one PR on more than one branch)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
low = text.lower()
errs = []
if not re.search(r"(?i)(list[^.]{0,80}head|read[^.]{0,80}open pr[^.]{0,80}before|existing pr[^.]{0,80}before)", low):
    errs.append("no deciding read (the branch is listed for an open PR by head BEFORE the POST)")
if "patch" not in low:
    errs.append("no PATCH leg (update the body/title when an open PR exists)")
if not re.search(r"(?i)post only when|post[^.]{0,60}none does|when none exists", low):
    errs.append("the POST-only-when-none condition is absent")
if not re.search(r"(?i)one open pr per branch|at most one[^.]{0,60}open pr", low):
    errs.append("the one-open-PR-per-branch law is absent")
if not re.search(r"(?i)(several|multiple|more than one) pr", low) or not re.search(r"(?i)enumerat[^.]{0,120}head|head[^.]{0,120}enumerat", low):
    errs.append("multi-PR tolerance: the close-out enumerates the run's PRs by head branch, never collapsed to the-PR")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  # Control: the pre-C10 shape — a bare create call with no deciding read —
  # reddens the same checker.
  { printf '## PR creation\n\nPOST the create call once; the run ends with the PR.\n'; } >"$TMP/p13-bare.md"
  python3 - "$TMP/p13-bare.md" <<'PY' >/dev/null 2>&1 \
    && fail "P13 control: a bare create call with no deciding read still passes — vacuous" || true
import re, sys
low = open(sys.argv[1], encoding="utf8").read().lower()
ok = (re.search(r"(?i)(list[^.]{0,80}head|read[^.]{0,80}open pr[^.]{0,80}before|existing pr[^.]{0,80}before)", low)
      and "patch" in low
      and re.search(r"(?i)post only when|post[^.]{0,60}none does|when none exists", low)
      and re.search(r"(?i)one open pr per branch|at most one[^.]{0,60}open pr", low)
      and re.search(r"(?i)(several|multiple|more than one) pr", low)
      and re.search(r"(?i)enumerat[^.]{0,120}head|head[^.]{0,120}enumerat", low))
sys.exit(0 if ok else 1)
PY
  ok "P13[AD-296 C10 AC4]: create-or-update (read decides, PATCH/POST), one-open-PR-per-branch, multi-PR enumeration by head (bare-create control rejected)"
fi

# --- P14 [AD-296 C13 AC2]: the PR-body lineage block -----------------------------------
# Every PR the run holds carries the lineage: a markdown link to the CARD and
# to the COORD SESSION (the session link in the /?session= form), stated once
# in the body section and applying to EVERY PR of a multi-PR run (Q10). Both
# links cite their homes (the precomputed cardLink law, the session-URL base);
# the block sits with the existing card-link footer, not a second copy.
if want p14; then
  python3 - "$SRC" <<'PY' || fail "P14[AD-296 C13 AC2]: $SRC's body section does not carry the lineage block (regression: every PR names the CARD and the COORD SESSION as markdown links — the join keys the reconcile needs — with the session link in its /?session= form, on every PR of the run)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
low = text.lower()
errs = []
if not re.search(r"(?i)(lineage|card link|links? to the card)[^.]{0,200}(coord|session)|lineage block", low):
    errs.append("no lineage-block wording (card link + coord-session link)")
if "/?session=" not in low:
    errs.append("no /?session= session-link form")
if not re.search(r"(?i)every pr|each pr|all pr", low):
    errs.append("the per-PR scope is absent (a multi-PR run carries the block on EACH — Q10)")
if not re.search(r"(?i)markdown link|\[[^\]]+\]\(", low):
    errs.append("no markdown-link form named")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  # Control: the lineage-stripped body — the pre-C13 shape — reddens the same
  # checker (the chunk's stripped-link falsifier).
  { printf '## PR body\\n\\nThe body is the ticket folder'"'"'s PR-body.json ending with the checklist blocks.\\n'; } >"$TMP/p14-stripped.md"
  python3 - "$TMP/p14-stripped.md" <<'PY' >/dev/null 2>&1 \
    && fail "P14 control: a lineage-stripped body still passes — vacuous" || true
import re, sys
low = open(sys.argv[1], encoding="utf8").read().lower()
ok = (re.search(r"(?i)(lineage|card link|links? to the card)[^.]{0,200}(coord|session)|lineage block", low)
      and "/?session=" in low and re.search(r"(?i)every pr|each pr|all pr", low)
      and re.search(r"(?i)markdown link|\[[^\]]+\]\(", low))
sys.exit(0 if ok else 1)
PY
  ok "P14[AD-296 C13 AC2]: the lineage block (card + coord-session markdown links, /?session= form, per-PR scope) is pinned; stripped falsifier rejected"
fi

printf 'PASS: pipeline-push-pr surface checks (%d ok)\n' "$checks"
