#!/usr/bin/env bash
# AD-485 C03 probe-record contract: PROBE.md in the ticket folder carries
# the owner-run exec block, the read-only facts with sources, and a
# verdict section. The probe is evidence on record only — it gates
# neither the C03 CPU raise nor C04 (batched-round Q3/Q6/Q7, 2026-12-24),
# so an UNDECIDED verdict is an honest pass here, not a failure.
#
# AC trace:
#   p1[AC2] PROBE.md exists and covers all four probe questions
#           (cgroup placement, docker info storage/driver, cpu.stat
#           throttling, docker system df sizing)
#   p2[AC3] a verdict line reads World A, World B, or UNDECIDED
#           (a World A/B verdict without pasted raw output fails review
#           — that pairing is a human review check, not a grep)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

PROBE=".agents/plans/2026/2026-12-chore-ad-485-raise-container-build-timeouts/PROBE.md"
[ -f "$PROBE" ] || { printf 'FAIL: p1: %s does not exist (C03 writes it)\n' "$PROBE" >&2; exit 1; }

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

for marker in '/proc/self/cgroup' 'docker info' 'cpu.stat' 'docker system df'; do
  grep -qF "$marker" "$PROBE" || fail "p1: PROBE.md lacks the '$marker' probe marker (AC2: all four questions must be covered)"
done
ok "p1: PROBE.md covers all four probe markers (/proc/self/cgroup, docker info, cpu.stat, docker system df) (AC2)"

grep -Eq 'World A|World B|UNDECIDED' "$PROBE" \
  || fail "p2: PROBE.md has no verdict line matching World A|World B|UNDECIDED (AC3)"
ok "p2: PROBE.md carries a World A / World B / UNDECIDED verdict line (AC3)"

printf 'PASS: forgejo-runner-probe checks (%d ok)\n' "$checks"