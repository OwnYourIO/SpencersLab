#!/usr/bin/env bash
# AD-278 C02 contract check (2026/2026-12-ad-278-dep-debian-13-slim-8aa5a7b,
# chunks/C02.md "## Tests", AC1/AC2/AC3/AC4): the digest bump and its test
# re-pin land as ONE pair — Dockerfile FROM and image-structure.sh BASE_IMAGE
# both carry the new digest literal byte-exactly, and neither file keeps the
# old one. Either half alone reddens image-structure.sh c2 (it asserts the
# FROM line matches BASE_IMAGE exactly), which is why the pair is forced
# (pair-whole law, AD-214/AD-221/AD-226 lineage) — this suite is the
# ticket-scoped guard that both halves moved together.
#
# T4 pins the AC3 no-annotation half: cf-95 D10 removed the dead
# `# renovate: datasource=docker` comment as misleading and the repo keeps
# base images untracked, so the line above FROM must not be one. (The
# one-hunk git-diff half of AC3 is review-read; this suite is static.)
#
# Designed-RED at test-write: both files carry the old digest, so T1/T2/T3
# fail at base; T4 is green at base (no annotation exists yet — it guards the
# dev against ADDING one).
#
# Prerequisites: none beyond git + grep.
#
# Usage (from the repo root):
#   bash tests/ad-278-dep-debian-13-slim/bump-pair.sh          # T1..T4
#   bash tests/ad-278-dep-debian-13-slim/bump-pair.sh T2       # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

DOCKERFILE="containers/coder-workspace/Dockerfile"
STRUCTURE="tests/coder-workspace/image-structure.sh"
OLD_DIGEST="sha256:62bd423aeee912639ca8ee681c2b762cb3e25137e0a92b20be455898a9f034ad"
NEW_DIGEST="sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected T1..T4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

for f in "$DOCKERFILE" "$STRUCTURE"; do
  [ -f "$f" ] || fail "precondition: $f is missing"
done

# ---------------------------------------------------------------------------
# T1 [AC1, AC4]: the Dockerfile FROM line is exactly the new-digest literal
#    (byte-identical to PR #2's head line — whole-line exact match, so a
#    partial digest or a trailing comment reddens here).
# ---------------------------------------------------------------------------
if want t1; then
  grep -qxF "FROM debian:13-slim@${NEW_DIGEST}" "$DOCKERFILE" \
    || fail "T1 [AC1]: $DOCKERFILE has no line exactly 'FROM debian:13-slim@${NEW_DIGEST}' — the C02 bump is missing or drifted"
  ok "T1 [AC1]: Dockerfile FROM is exactly the new-digest literal"
fi

# ---------------------------------------------------------------------------
# T2 [AC2, AC4]: image-structure.sh BASE_IMAGE is the same new-digest
#    literal — the c2 re-pin half of the pair (c2 then asserts the FROM
#    match itself when the suite runs).
# ---------------------------------------------------------------------------
if want t2; then
  grep -qxF "BASE_IMAGE='debian:13-slim@${NEW_DIGEST}'" "$STRUCTURE" \
    || fail "T2 [AC2]: $STRUCTURE has no line exactly \"BASE_IMAGE='debian:13-slim@${NEW_DIGEST}'\" — the c2 re-pin half of the pair is missing"
  ok "T2 [AC2]: image-structure.sh BASE_IMAGE is exactly the new-digest literal"
fi

# ---------------------------------------------------------------------------
# T3 [AC1+AC2 pair-whole]: neither file carries the old digest anymore — a
#    one-sided move (bump without re-pin or vice versa) reddens here and in
#    image-structure.sh c2. Plan-folder history files keep their literals;
#    only the two bumped files are swept.
# ---------------------------------------------------------------------------
if want t3; then
  for f in "$DOCKERFILE" "$STRUCTURE"; do
    if grep -q "$OLD_DIGEST" "$f"; then
      fail "T3 [pair-whole]: $f still carries the old digest ${OLD_DIGEST:0:19}… — the pair must move together"
    fi
  done
  ok "T3 [pair-whole]: no stale old-digest literal in either bumped file"
fi

# ---------------------------------------------------------------------------
# T4 [AC3]: no `# renovate:` annotation was added above the FROM line —
#    cf-95 D10 removed the dead annotation as misleading; base images stay
#    untracked. Green at base; guards the dev against re-adding it.
# ---------------------------------------------------------------------------
if want t4; then
  above=$(grep -B1 -F "FROM debian:13-slim@${NEW_DIGEST}" "$DOCKERFILE" \
            | head -n 1 || true)
  case "$above" in
    "# renovate:"*) fail "T4 [AC3]: a '# renovate:' annotation sits above the FROM line — cf-95 D10 removed it as misleading; base images stay untracked" ;;
  esac
  ok "T4 [AC3]: no renovate annotation above the FROM line"
fi

printf '%d check(s) ok\n' "$checks"