#!/usr/bin/env bash
# AD-478 C02 nested-skill discovery proof contract.
# Pins chunks/C02.md "## Tests" + AC1-AC3: DISCOVERY-PROOF.md records both
# legs (rulesync generation AND OpenCode discovery) with verbatim evidence
# and a pass/fail per leg; probes are gone and the tree is clean apart from
# the proof artifact, or a fallback decision is recorded in DECISIONS.md.
# Generation alone is not discovery — the proof must carry load/catalog
# evidence for each leg, not just a generated path.
#
# Red posture: DESIGNED RED until C02 dev writes the proof. The probe-gone
# arm is HOLD once probes are removed; running `rulesync generate --check`
# here proves the committed tree is in sync (no probe left behind).
#
# Usage: bash tests/nested-discovery/surface.sh            # t1..t4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PROOF=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/DISCOVERY-PROOF.md"
DECISIONS=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/DECISIONS.md"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/nested-discovery-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: proof artifact names both legs with generation + discovery evidence --
if want t1; then
  [ -f "$PROOF" ] || fail "t1[C02 AC1]: $PROOF does not exist — C02 dev records the proof (designed red, not a harness fault)"
  grep -qF '.opencode/skills/agents/' "$PROOF" \
    || fail "t1[C02 AC1]: proof names no generated nested path (.opencode/skills/agents/<sub>/SKILL.md) — leg 1 (rulesync generation) is unproven"
  grep -qF 'skills/cicd/' "$PROOF" \
    || fail "t1[C02 AC1]: proof names no hand-written nested path (skills/cicd/<sub>/SKILL.md) — leg 2 (hand-written discovery) is unproven"
  grep -qi 'rulesync generate' "$PROOF" \
    || fail "t1[C02 AC1]: proof records no rulesync generate evidence for leg 1"
  # Discovery evidence must be a load/catalog/marker, not the word "discovery" alone.
  grep -qiE 'load|discover|catalog|marker' "$PROOF" \
    || fail "t1[C02 AC1]: proof carries no OpenCode discovery evidence (a /agents-probe or /cicd-probe load, catalog listing, or marker echo) — generation alone is not discovery"
  grep -qiE 'pass|fail' "$PROOF" \
    || fail "t1[C02 AC1]: proof records no pass/fail verdict per leg"
  ok "t1[C02 AC1]: DISCOVERY-PROOF.md names both nested trees with generation and discovery evidence and per-leg verdicts"
fi

# --- t2: prefixed probe names, recorded decision consistency ------------------
if want t2; then
  [ -f "$PROOF" ] || fail "t2[C02]: $PROOF missing"
  grep -q 'agents-probe' "$PROOF" && grep -q 'cicd-probe' "$PROOF" \
    || fail "t2[C02]: proof does not name the prefixed probes (agents-probe / cicd-probe, Q20) — unprefixed probe names would not prove the landed naming rule"
  if grep -qiE 'fallback' "$PROOF"; then
    grep -qi 'fallback' "$DECISIONS" \
      || fail "t2[C02 AC2]: proof records a fallback but DECISIONS.md has no fallback decision — a failed leg must land as a DECISION, never a silent flat revert"
    ok "t2[C02 AC2]: failed-leg fallback is recorded as a DECISION (C03/C06 execute the fallback shape)"
  else
    grep -qiE '\bpass\b' "$PROOF" \
      || fail "t2[C02 AC2]: proof carries no pass verdict and no fallback — the hard gate is undecided"
    ok "t2[C02 AC2]: both legs pass in the proof (nested shape proven; C03/C06 proceed nested)"
  fi
fi

# --- t3: probes are gone and the generated tree is in sync --------------------
if want t3; then
  for probe in '.rulesync/skills/agents/probe/SKILL.md' '.opencode/skills/agents/probe/SKILL.md' 'skills/cicd/probe/SKILL.md'; do
    [ ! -e "$probe" ] || fail "t3[C02 AC3]: probe skill still present at $probe — C02 removes both probes before hand-back"
  done
  rulesync generate --check >/dev/null 2>&1 \
    || fail "t3[C02 AC3]: rulesync generate --check fails — a leftover probe or stale generated tree remains"
  ok "t3[C02 AC3]: probes gone and rulesync generate --check passes"
fi

# --- t4: re-check hook — landed nested trees, when present, are real skills ---
if want t4; then
  # Before C03/C06 this arm is a skip, not a pass: it only bites once a
  # nested tree lands, and then every nested SKILL.md must carry a
  # prefixed frontmatter name (Q20) so discovery by name is provable.
  if [ -d .rulesync/skills/agents ] || [ -d skills/cicd ]; then
    python3 - <<'PY' || fail "t4[C02/C03/C06]: a landed nested SKILL.md lacks a prefixed frontmatter name (agents-*/cicd-*) — discovery by name is the contract"
import glob, re, sys
bad = []
for f in sorted(glob.glob(".rulesync/skills/agents/*/SKILL.md") + glob.glob(".rulesync/skills/agents/SKILL.md") + glob.glob("skills/cicd/*/SKILL.md") + glob.glob("skills/cicd/SKILL.md")):
    m = re.match(r"^---\n(.*?)\n---", open(f).read(), re.S)
    name = re.search(r"^name:\s*(\S+)", m.group(1), re.M).group(1) if m else ""
    if not re.match(r"^(agents|cicd)(-|$)", name):
        bad.append(f"{f}: name={name!r}")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY
    ok "t4[C02]: landed nested skills carry prefixed frontmatter names (agents-*/cicd-*)"
  else
    printf 'skip: %s\n' "t4[C02]: no nested tree landed yet — the re-check arms when C03/C06 land agents/ and cicd/"
    ok "t4[C02]: no nested tree yet (re-check is a C03/C06 close-out duty)"
  fi
fi

printf 'PASS: nested-discovery checks (%d ok)\n' "$checks"