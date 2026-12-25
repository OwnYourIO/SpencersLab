#!/usr/bin/env bash
# AD-478 F04 loop-governance record + final parity sweep contract.
# Pins chunks/F04.md AC1-AC2: the renovate-followup loopFingerprint
# rotation recorded as an owner re-approval leg (no schedule claimed
# live, loop file byte-unchanged by the chunk), the host-leak and
# old-name greps over the fusion scope, and the role-firewall census
# (every agent source denies every agents-role-* except its own).
# The full affected-suite run is the chunk's Plan Commands, not this
# file; the firewall census here re-derives it independently of
# tests/agent-perms A26 so a re-pin there cannot mask a census gap.
#
# Red posture: DESIGNED RED until F04 dev records the owner leg.
#
# Usage: bash tests/fusion-parity/surface.sh            # p1..p4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["p$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^p[1-4]$ ]] || fail "unknown check id '$a' (expected p1..p4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }
FOLDER=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg"

# --- p1: loopFingerprint rotation recorded as owner re-approval leg ------------
if want p1; then
  python3 - "$FOLDER" <<'PY' || fail "p1[F04 AC1]: the loop-governance record (OWNER-LEGS.md or a dedicated root record, not the plan/chunks) does not state the rotation as an owner re-approval leg, that no schedule is live, or that the loop file was not further edited"
import glob, re, sys
hits = []
# Plan files and chunk files prescribe the record; they are not the record.
skip = {"2026-12-23-refactor-ad-478-refactor-agent-context-reorg.md",
        "2026-12-23-refactor-ad-478-refactor-agent-context-reorg-fusion.md"}
for p in glob.glob(sys.argv[1] + "/*.md"):
    if p.split("/")[-1] in skip:
        continue
    text = open(p, encoding="utf-8").read()
    if "loopFingerprint" in text and "renovate-followup" in text:
        hits.append(text)
if not hits:
    print("no record mentions both loopFingerprint and renovate-followup"); sys.exit(1)
blob = "\n".join(hits).lower()
need = {
    "owner re-approval": r"owner.{0,60}re-?approv|re-?approv.{0,60}owner",
    "no schedule live": r"no schedule.{0,40}live|not live|no live schedule",
    "rotation": r"rotat",
    "no further edit to loop file": r"no further edit|not further edited|byte-unchanged|no edit to",
}
missing = [k for k, pat in need.items() if not re.search(pat, blob, re.S)]
if missing:
    print("loop-governance record missing: " + "; ".join(missing)); sys.exit(1)
PY
  ok "p1[F04 AC1]: loopFingerprint rotation is recorded as an owner re-approval leg; no schedule claimed live; loop file not further edited"
fi

# --- p2: loop file byte-frozen vs the fusion replan base ----------------------
if want p2; then
  # The fusion replan commit is the last base state before F01-F04; the
  # loop file must match it. Skip (not fail) when the replan commit is
  # unreachable on a rebased history — the record in p1 is the durable
  # claim, and a missing anchor must not mask it.
  if git cat-file -e e7a9e42b69d21163b995f6f8f8ea60249dc8cebe:.agents/loops/renovate-followup.md 2>/dev/null; then
    git show e7a9e42b69d21163b995f6f8f8ea60249dc8cebe:.agents/loops/renovate-followup.md > /tmp/opencode/f04-loop-base.md
    cmp -s /tmp/opencode/f04-loop-base.md .agents/loops/renovate-followup.md \
      || fail "p2[F04 AC1]: .agents/loops/renovate-followup.md differs from the fusion-replan base — F04 edits no loop file"
    ok "p2[F04 AC1]: renovate-followup.md is byte-identical to the fusion-replan base"
  else
    printf 'skip: %s\n' "p2[F04 AC1]: fusion-replan anchor e7a9e42b unreachable — byte-freeze unprovable on this history; p1 record governs"
    checks=$((checks + 1))
  fi
fi

# --- p3: host-leak + old-name parity greps over the fusion scope --------------
if want p3; then
  hits=$(grep -rn 'spencerslab\.com\|scifi\.farm' .rulesync/skills/boards* .rulesync/skills/agents* 2>/dev/null || true)
  [ -z "$hits" ] || fail "p3[F04 AC2]: host literals remain in boards*/agents* skills: $hits"
  python3 - <<'PY' || fail "p3[F04 AC2]: old pointer file name remains outside this harness"
import os, sys
bad = []
for base in (".rulesync", "skills", "tests", ".opencode/plugin"):
    for root, _, files in os.walk(base):
        for fn in files:
            if fn == "surface.sh":
                continue
            p = os.path.join(root, fn)
            try: text = open(p, encoding="utf-8", errors="ignore").read()
            except OSError: continue
            if "<PROJECT_NAME>-board.yaml" in text or "SpencersLab-board.yaml" in text:
                bad.append(p)
if bad:
    print("old pointer file name remains in: " + ", ".join(sorted(bad))); sys.exit(1)
PY
  hits=$(grep -rn 'Inbox (Backlog swimlane)\|Inbox.*(Backlog swimlane' .rulesync/skills/boards* 2>/dev/null || true)
  [ -z "$hits" ] || fail "p3[F01 AC4]: control-card Inbox prose still reads Backlog swimlane: $hits"
  ok "p3[F04 AC2]: no host literals in boards*/agents*, no old pointer name, no Backlog-swimlane Inbox prose"
fi

# --- p4: role-firewall deny-row census ----------------------------------------
if want p4; then
  python3 - .rulesync/subagents .rulesync/skills <<'PY' || fail "p4[F04 AC2]: firewall census broken — some agent source does not deny every agents-role-* except its own"
import glob, os, re, sys, yaml
sub, skl = sys.argv[1], sys.argv[2]
roles = sorted(os.path.basename(os.path.dirname(p)) for p in glob.glob(skl + "/agents-role-*/SKILL.md"))
if not roles:
    print("no agents-role-* skills found"); sys.exit(1)
def perms(path):
    m = re.match(r"^---\n(.*?)\n---", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    if isinstance(fm.get("opencode"), dict) and "permissions" in fm["opencode"]:
        return fm["opencode"].get("permissions") or []
    return fm.get("permissions") or []
bad = []
for src in sorted(glob.glob(sub + "/*.md")):
    name = os.path.basename(src)[:-3]
    denies = {r.get("resource") for r in perms(src) if r.get("action") == "skill" and r.get("effect") == "deny"}
    want = {r for r in roles if r != f"agents-role-{name.removeprefix('agent-')}"}
    # Only agents whose own role skill exists hold an exception; every
    # other source denies the whole roster. agent-* sources map to
    # agents-role-<stem>; standalone names map to no role skill.
    if name in ("agent-board-coord", "agent-variant-coord", "agent-dep-coord"):
        own = "agents-role-coord"
    elif name == "agent-dep-mgr":
        own = "agents-role-dependency"
    elif name.startswith("agent-"):
        own = f"agents-role-{name.removeprefix('agent-')}"
    else:
        own = None
    want = {r for r in roles if r != own} if own in roles else set(roles)
    if not want.issubset(denies):
        bad.append(f"{name}: missing denies for {sorted(want - denies)}")
    if own in roles and own in denies:
        bad.append(f"{name}: denies its OWN role skill {own}")
if bad:
    print("\n".join(bad)); sys.exit(1)
print(f"firewall census: {len(roles)} roles, {len(glob.glob(sub + '/*.md'))} sources")
PY
  ok "p4[F04 AC2]: every agent source denies every agents-role-* except its own (firewall byte-identical shape)"
fi

printf 'PASS: fusion-parity checks (%d ok)\n' "$checks"
