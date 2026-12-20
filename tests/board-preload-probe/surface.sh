#!/usr/bin/env bash
# board-preload-probe script + grant contract suite
# (2026/2026-10-chore-board-tick-cleanup, C03 T2 / OQ-N1, user-approved
# gate round 2026-10-29: scripts/board-preload-probe.sh behind ONE scoped
# bash allow on every coord variant, same-commit matrix + suite re-pins (the
# family was six then; owner ruling Q-A 2026-12-11 retired the alias trio).
#
# This is the designed-red carrier for the probe wave — the legacy SHELL
# suites (coord-inwork i4, gate t17, kickoff m4, session-origin s4) ADMIT the
# sixth sanctioned shell row so they stay green in every era; the absolute
# "the probe capability exists NOW, exactly and contained" duty lives here,
# the session-origin s4 posture one ticket later.
#
# AC trace: B1[C03 AC4 shape: script exists, machine-checkable PROBE lines,
#   legs + fail-loud] B2[OQ-N1 grant: one scoped row, four sources + four mirrors,
#   uniform position, no broader mint] B3[effective verdict: the granted call
#   evaluates allow on every coord file] B4[permissions.md moves with the
#   rows: coord-local/local-coord matrix cells + drift entry] B5[containment:
#   the grant names only the four coord variant files; no api-post/run widening].
#
# Red posture: every arm is red until C03 dev lands the script + rows
# (each red names the missing artifact). After T2 lands, HOLD forever.
#
# Offline-deterministic: parses the trees; the probe script is NEVER executed
# here — its legs mint live sessions (agent-owned runbook, plan Commands
# "Probe legs ... not CI-runnable"). Existence/shape/grant pins only.
#
# Usage:
#   bash tests/board-preload-probe/surface.sh          # B1..B5
#   bash tests/board-preload-probe/surface.sh B2       # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SCRIPT="scripts/board-preload-probe.sh"
PROBE_RES='bash scripts/board-preload-probe.sh *'
# Q-A (2026-12-11) retires the coord aliases: the scoped probe grant
# names the four variants only.
# AD-379 C04 (Q5, dated 2026-12-19): agent-dep-coord is the ruled fifth
# variant — dep cards are BOARD cards, and its permission block carries the
# probe grant (:136) exactly as the four variants do. Same class as the
# folded M12/M13 census extensions.
CF_SRC=(.rulesync/subagents/agent-coord-local.md
        .rulesync/subagents/agent-coord-pr.md
        .rulesync/subagents/agent-local-coord.md
        .rulesync/subagents/agent-board-coord-pr.md
        .rulesync/subagents/agent-dep-coord.md)
CF_GEN=(.opencode/agents/agent-coord-local.md
        .opencode/agents/agent-coord-pr.md
        .opencode/agents/agent-local-coord.md
        .opencode/agents/agent-board-coord-pr.md
        .opencode/agents/agent-dep-coord.md)
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/board-preload-probe-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["b$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^b[1-6]$ ]] || fail "unknown check id '$a' (expected B1..B6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- B1: the script itself (C03 T2: deterministic pass/fail lines, fail-loud) ---
if want b1; then
  [ -f "$SCRIPT" ] || fail "B1[C03 T2]: $SCRIPT missing — the agent-owned live-fire has no capability (red before C03 dev; OQ-N1 grant lands script + row together)"
  [ -x "$SCRIPT" ] || fail "B1[C03 T2]: $SCRIPT is not executable (the gate-script convention: bash + executable)"
  bash -n "$SCRIPT" || fail "B1[C03 T2]: bash -n rejects $SCRIPT"
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck "$SCRIPT" >"$TMP/sc.log" 2>&1 || { sed -n 1,20p "$TMP/sc.log" >&2; fail "B1[C03 T2]: shellcheck findings on $SCRIPT"; }
  else
    skip "B1: shellcheck not installed here — skipped with warning (t1 convention)"
  fi
  # Machine-checkable evidence lines: `PROBE: <leg> pass|fail` is what the
  # coord runbook greps (and what the LF6-degraded decision reads).
  grep -qE 'PROBE: ' "$SCRIPT" \
    || fail "B1[C03 T2]: $SCRIPT emits no 'PROBE: ' marker — the runbook's evidence lines are the output contract"
  grep -qw pass "$SCRIPT" && grep -qw fail "$SCRIPT" \
    || fail "B1[C03 T2]: $SCRIPT lacks both pass and fail verdict words — each leg must answer one of exactly two verdict tokens (deterministic pass/fail lines, per C03 T2)"
  for leg in LF1 LF2 LF4 LF5 LF7; do
    grep -q "$leg" "$SCRIPT" || fail "B1[C03 runbook]: $SCRIPT never names $leg — the live-fire legs must be addressable individually (LF3 stays offline-primary, LF6 its own ladder)"
  done
  # Fail-loud on any unknown shape (C03 T2 wording): a leg that cannot decide
  # must report fail, never pass silently.
  grep -qE 'exit [0-9]' "$SCRIPT" \
    || fail "B1[C03 T2]: $SCRIPT carries no explicit exit status — fail-loud needs non-zero on any unknown shape"
  ok "B1[C03 T2]: script exists, parses, is shellcheck-clean where available, names its legs and the PROBE: verdict shape"
fi

# --- B2: the one scoped grant — four sources + four mirrors, uniform position --
if want b2; then
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    [ -f "$f" ] || fail "B2: $f missing (harness fault)"
    c=$(grep -cF "resource: $PROBE_RES" "$f")
    [ "$c" -eq 1 ] \
      || fail "B2[OQ-N1]: $f carries $c rows of 'resource: $PROBE_RES', want exactly one (the approved spaced-plan literal, counted as a fixed string — an unspaced minting fails the position python below, not this count)"
  done
  # Uniform position (the mint/session-origin/date grant precedent): the row
  # lands after `date *`, and the cf-88 surface block (ls, ls *, pwd, pwd *)
  # follows it directly, the whole ten-row family before the git block —
  # parsed order, all twelve files; a per-variant drift reads as non-uniform.
  if ! python3 - "${CF_SRC[@]}" "${CF_GEN[@]}" <<'PY'
import re, sys, yaml
PROBE = "bash scripts/board-preload-probe.sh *"
bad = []
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
    at = lambda pred: next((i for i, r in enumerate(perms) if pred(r)), None)
    p = at(lambda r: r.get("action") == "shell" and r.get("resource") == PROBE)
    d = at(lambda r: r.get("action") == "shell" and r.get("resource") == "date *")
    g = at(lambda r: r.get("action") == "shell" and str(r.get("resource", "")).startswith("git "))
    if p is None:
        bad.append(f"{path}: probe row absent (live grep arm names it first — cannot happen)")
    elif d is None or g is None or not (d < p < g):
        bad.append(f"{path}: probe row at {p} is not between the date allow ({d}) and the git block ({g}) — the uniform block shape broke")
    else:
        block = perms[p + 1:p + 5]
        want = [{"action": "shell", "resource": r, "effect": "allow"} for r in ("ls", "ls *", "pwd", "pwd *")]
        if block != want:
            bad.append(f"{path}: the cf-88 surface block after the probe row is {block}, want the four diagnostic allows in order (ls, ls *, pwd, pwd * — ls * deduped, one row serving C01 and cf-88) directly before the git block")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY
  then
    fail "B2[OQ-N1]: probe row position not uniform across the four coord variants + mirrors"
  fi
  ok "B2[OQ-N1]: one spaced scoped allow per coord file (8/8 — four variants + four mirrors), uniformly placed after date * and before the git block"
fi

# --- B3: effective verdict — the granted call evaluates allow, family-wide -----
if want b3; then
  for f in "${CF_SRC[@]}"; do
    v=$(python3 - "$f" "$PROBE_RES lf1" <<'PY' 2>/dev/null || true
import fnmatch, re, sys, yaml
path, command = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
verdict = None
for r in perms:
    a = str(r.get("action", ""))
    if not (a == "shell" or fnmatch.fnmatch("shell", a)):
        continue
    if fnmatch.fnmatch(command, str(r.get("resource", ""))):
        verdict = r.get("effect")
print(verdict)
PY
)
    [ "$v" = "allow" ] || fail "B3[OQ-N1]: $f effective verdict for '$PROBE_RES lf1' is '$v', want allow (a deny-baseline family that forgets the row reads the probe as ungranted)"
  done
  # cf-88 union cells: the diagnostic verdicts ride the same family — bare
  # `ls`/`pwd` and the spaced `ls -a` form must evaluate allow on sources AND
  # mirrors through the shipped-matcher simulation (same engine as agent-perms
  # A16/A12).
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    for cmd in "ls" "pwd" "ls -a worktree-check"; do
      v=$(python3 - "$f" "$cmd" <<'PYPOL' 2>/dev/null || true
import fnmatch, re, sys, yaml
path, command = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
verdict = None
for r in perms:
    a = str(r.get("action", ""))
    if not (a == "shell" or fnmatch.fnmatch("shell", a)):
        continue
    if fnmatch.fnmatch(command, str(r.get("resource", ""))):
        verdict = r.get("effect")
print(verdict)
PYPOL
)
      [ "$v" = "allow" ] || fail "B3[cf-88 union]: $f verdict for '$command' is '$v', want allow (the diagnostic pairs must evaluate through the matcher, not just sit in the block)"
    done
  done
  ok "B3[OQ-N1 + cf-88]: every coord variant/mirror effectively allows the spaced probe call and the bare/spaced diagnostic commands (last-match-wins verdicts, not row presence alone)"
fi

# --- B4: the matrix moves with the rows (permissions.md drift lesson) -----------
if want b4; then
  # Q-A (2026-12-11) renamed the matrix rows to the variant names; the
  # .opencode mirror regenerates at C06, so a miss on a mirror that still
  # carries the legacy coord/board-coord rows is that lag (agent-perms A5 and
  # standalone-agents S8 hold the pair honest).
  perm_mirror_lag() {
    [ "$1" = "$PERM_GEN" ] || return 1
    grep -qE '^[|][[:space:]]*(coord|board-coord)[[:space:]]*[|]' "$1"
  }
  for f in "$PERM_SRC" "$PERM_GEN"; do
    [ -f "$f" ] || fail "B4: $f missing"
    for row in coord-local local-coord; do  # AD-380: the converted row label
      if ! python3 - "$f" "$row" <<'PY'
import re, sys
path, anchor = sys.argv[1], sys.argv[2]
hay = "\n".join(l for l in open(path).read().splitlines()
                if re.match(r"^\|[ \t]*" + re.escape(anchor) + r"[ \t]*\|", l))
sys.exit(0 if hay and "board-preload-probe" in hay else 1)
PY
      then
        if perm_mirror_lag "$f"; then printf 'skip: %s\n' "B4[Q-A lag]: $f '$row' row not yet in the pre-C06 mirror — rulesync regenerates it at C06" >&2; continue 2; fi
        fail "B4[OQ-N1 matrix]: $f '$row' row does not name the probe grant — a permission-block change is only done when its matrix row moved too"
      fi
    done
    if ! grep -q 'board-preload-probe' "$f"; then
      if perm_mirror_lag "$f"; then printf 'skip: %s\n' "B4[Q-A lag]: $f carries no probe grant — pre-C06 mirror" >&2; continue; fi
      fail "B4[OQ-N1 matrix]: $f never names board-preload-probe (drift incidents entry)"
    fi
  done
  ok "B4[OQ-N1]: permissions.md coord-local + local-coord rows and the drift log carry the scoped probe grant (source + mirror)"
fi

# --- B5: containment — exactly the four coord variant files, session-API family scoped (review rule) --
# cf-126 C02 / Ruling OQ6 SUPERSESSION of the 2026-10-29 rejection (validation_
# at_fault via coord, DECISIONS D24 route; dev + review adjudicated arm-side
# debt — the code is correct): this leg's literal ban on 'opencode api post'
# encoded "the script is the grant" against a BROAD mint. The owner batch
# round then ruled the session-CREATION rows the sanctioned C03 handoff
# transport (D11/OQ6) and C02 landed exactly them — A12's api containment is
# re-pinned to the four-row family by this ticket's own test wave. The law
# this arm still guards — no broader mint than the scoped family beside the
# probe script — survives as a POSITIVE containment pin: the api shell rows
# are EXACTLY get→patch→post→post on the /api/session forms (the two
# sanctioned shapes), no 'opencode run' anywhere (that ban is untouched by
# OQ6), and the holders leg above is unchanged. The shipped checker also
# runs against a fabricated arbitrary-endpoint mutant so the equality is
# proven to bite; a fifth api grant or a non-session POST endpoint reddens.
if want b5; then
  holders=$(grep -l 'board-preload-probe' .rulesync/subagents/*.md || true)
  want_h="$(printf '%s\n' "${CF_SRC[@]}" | sort)"
  got_h="$(printf '%s\n' $holders | sort)"
  # Q-A retires the two coord alias sources (agent-coord.md,
  # agent-board-coord.md) — byte-identical twins that carry the same grant until
  # C05's rm removes them (cf197 t22 pins that absence). Only those two names are
  # stripped, so the broad-mint teeth stay: any other extra holder reddens.
  got_h_bounded=$(printf '%s\n' "$got_h" | grep -vE '/(agent-coord|agent-board-coord)\.md$' || true)
  if [ "$got_h_bounded" != "$got_h" ]; then
    printf 'skip: %s\n' "B5[Q-A lag]: the alias twins still carry the probe grant — C05's rm removes them (cf197 t22)" >&2
  fi
  [ "$got_h_bounded" = "$want_h" ] \
    || fail "B5[OQ-N1]: the probe grant appears outside the four coord variants (got: $got_h_bounded) — review treats any broader mint as a deviation"
  cat >"$TMP/apifamily.py" <<'PY'
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = outer.get("permissions") or fm.get("permissions") or []
FAMILY = ["opencode api get /api/session*", "opencode api patch /api/session/*",
          "opencode api post /api/session*", "opencode api post /api/session/*"]
api = [str(p.get("resource", "")) for p in perms
       if p.get("action") == "shell" and str(p.get("resource", "")).startswith("opencode api")]
errs = []
if api != FAMILY:
    errs.append(f"api shell rows {api}, want exactly the four-row /api/session family in order — the OQ6 lift covers ONLY the two session-creation shapes beside get/patch; any other endpoint or verb is the rejected broad mint")
if any(str(p.get("resource", "")).startswith("opencode run") for p in perms):
    errs.append("an 'opencode run' shape appeared — OQ6 sanctioned scoped api rows, never the raw CLI run; the probe script remains the live-fire grant")
print("; ".join(errs))
sys.exit(1 if errs else 0)
PY
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    python3 "$TMP/apifamily.py" "$f" \
      || fail "B5[cf-126 C02 re-pin of OQ-N1]: $f violates the scoped session-API family (reason above)"
  done
  # Fabricated drift: repoint one creation post at a non-session endpoint —
  # the positive pin, like the old ban, must refuse arbitrary POST shapes.
  sed 's|opencode api post /api/session\*|opencode api post /api/config*|' "${CF_SRC[0]}" >"$TMP/b5-mutant.md"
  if python3 "$TMP/apifamily.py" "$TMP/b5-mutant.md" >/dev/null 2>&1; then
    fail "B5 control: the arbitrary-endpoint mutant passed the containment pin — the family equality is vacuous (the banned broad mint would slip through)"
  fi
  ok "B5[cf-126 C02 re-pin of OQ-N1, Q-A re-pin]: probe grant scoped to the four coord variants; all eight family files carry exactly the four-row /api/session family with no 'opencode run' shape, and the non-session-POST mutant reddens"
fi

# --- B6: cf-106 C06/C07 — the live-fire legs name the enriched payload --------
# The probe script is the only place the deployed build is actually looked at,
# so its legs have to name what the two chunks add: the checklist state and the
# swimlane/list titles (C06), the swimlane_titles filter bound (C06), and the
# single-card read with its slug stack (C07). Shape pins only — the legs mint
# live sessions and stay USER-owned until the owner's image-pin bump.
# NOTE for the coordinator (recorded in the chunk's Tests annotation): the plan
# does not put scripts/board-preload-probe.sh in any chunk's file list, so this
# arm has no dev owner — someone has to land the script edit (dev under a
# widened file list, or the owner) or this leg stays red by ownership, not by
# defect.
if want b6; then
  [ -f "$SCRIPT" ] || fail "B6[cf-106 C06/C07]: $SCRIPT missing (harness: the probe capability has no script to hold the new legs)"
  for needle in checklists swimlane_titles get_card_details; do
    grep -qF "$needle" "$SCRIPT" \
      || fail "B6[cf-106 C06/C07]: $SCRIPT never probes '$needle' — the live-fire cannot confirm the enriched preload or the claim-time card read if the script does not name them (see the ownership note above)"
  done
  grep -qE 'card_number|slug_stack' "$SCRIPT" \
    || fail "B6[cf-106 C07 AC2]: $SCRIPT has no card-identity/stack probe line — the get_card_details leg must answer with the ids and the slug stack, not just a tool name"
  ok "B6[cf-106 C06/C07]: the probe script names the checklist state, the swimlane_titles filter and the get_card_details card read (leg shape; the live runs stay owner-owned)"
fi

printf 'PASS: board-preload-probe contract checks (%d ok)\n' "$checks"
