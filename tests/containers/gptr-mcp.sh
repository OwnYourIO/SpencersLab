#!/usr/bin/env bash
# AD-388 C03 contract, container half: the containers/gptr-mcp Dockerfile
# grep test (C03 AC5), from the chunk's "## Tests" section. The Dockerfile
# pins assafelovic/gptr-mcp at a build-time commit (upstream is dormant, last
# push 2025-11-07 — RESEARCH contradiction note: default branch is `master`,
# never `main`), and serves streamable-http on 8000. The embedding bake was
# DROPPED 2026-12-19 by owner ruling (DECISIONS) — g6 now asserts the drop's
# absence shape. AC trace:
#   g1[AC5] renovate git-refs annotation + ARG sha pin present and parseable
#   g2[AC5] branch posture is master (no main anywhere)
#   g3[AC5] base python:3.13-slim-bookworm (cp313 numpy constraint)
#   g4[AC5] non-root uid 65532
#   g5[AC5] fastmcp>=2.8.0 + gpt-researcher from PyPI, drift documented
#   g6[ruling 2026-12-19] bake DROPPED: no sentence-transformers/torch install
#     layer, no HF_HOME env, no model bake layer; header records the drop
#   g7[AC5] MCP_TRANSPORT=streamable-http in image env or entrypoint; EXPOSE 8000
#
# No docker daemon exists in agent sessions (AGENTS.md): `docker build` stays
# CI-deferred (build-containers on the pushed branch); these greps are the
# local gate. Usage: bash tests/containers/gptr-mcp.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DOCKERFILE="containers/gptr-mcp/Dockerfile"
[ -f "$DOCKERFILE" ] || { echo "fail: precondition: $DOCKERFILE is missing"; exit 1; }

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# g1: the renovate annotation the git-refs manager parses, and the ARG it
# bumps, in the containers/gpt-researcher pattern (annotation directly above
# the ARG, default a full 40-hex sha).
grep -Eq '^# renovate: datasource=git-refs depName=assafelovic/gptr-mcp' "$DOCKERFILE" \
  || fail "g1: no '# renovate: datasource=git-refs depName=assafelovic/gptr-mcp' annotation"
grep -Eq '^ARG GPTR_MCP_VERSION=[0-9a-f]{40}' "$DOCKERFILE" \
  || fail "g1: no 'ARG GPTR_MCP_VERSION=<40-hex sha>' pin"
ok "g1: renovate git-refs annotation + sha ARG parse (C03 AC5)"

# g2: upstream's default branch is master; a main-branch pin 404s (RESEARCH
# contradiction note). The bare annotation lets renovate follow the default
# branch; an explicit branch reference, if any, must say master.
if grep -Eq '(\-\-branch[= ]main|branch=main|@main)' "$DOCKERFILE"; then
  fail "g2: a main-branch reference appears (branch posture must be master)"
fi
ok "g2: no main-branch reference — posture is master (C03 AC5)"

# g3: cp313 base, matching the backend image's numpy constraint.
grep -Eq '^FROM python:3\.13-slim-bookworm' "$DOCKERFILE" \
  || fail "g3: base is not python:3.13-slim-bookworm"
ok "g3: base python:3.13-slim-bookworm (C03 AC5)"

# g4: non-root uid 65532 (the fleet's scratch-user convention).
grep -Eq '(USER 65532|--uid 65532|uid=65532)' "$DOCKERFILE" \
  || fail "g4: no non-root uid 65532"
ok "g4: non-root uid 65532 (C03 AC5)"

# g5: fastmcp floor + gpt-researcher from PyPI, with the accepted-drift note
# (Q3) in the header.
grep -Eq 'fastmcp>=2\.8\.0' "$DOCKERFILE" \
  || fail "g5: no 'fastmcp>=2.8.0' install"
grep -Eq 'pip install.*gpt-researcher|gpt-researcher[><=]' "$DOCKERFILE" \
  || fail "g5: no gpt-researcher PyPI install"
grep -qi 'drift' "$DOCKERFILE" \
  || fail "g5: header does not document the accepted PyPI drift (Q3)"
ok "g5: fastmcp>=2.8.0 + gpt-researcher from PyPI, drift documented (C03 AC5)"

# g6: the embedding bake was DROPPED 2026-12-19 by owner ruling — the image
# must NOT carry it. Line-anchored absence greps, never bare-word greps: the
# header legitimately records the drop and names the packages in that record.
if grep -Eq '^RUN pip install.*sentence-transformers' "$DOCKERFILE"; then
  fail "g6: a pip install layer still installs sentence-transformers (bake dropped by ruling)"
fi
if grep -Eq '^RUN pip install.*torch' "$DOCKERFILE"; then
  fail "g6: a pip install layer still installs torch (bake dropped by ruling)"
fi
if grep -Eq '^ENV[[:space:]]+HF_HOME' "$DOCKERFILE"; then
  fail "g6: an HF_HOME env line remains (bake dropped by ruling)"
fi
if grep -Eq '^RUN .*SentenceTransformer|^RUN .*all-MiniLM' "$DOCKERFILE"; then
  fail "g6: a model bake layer remains (bake dropped by ruling)"
fi
grep -Eqi '^#.*(drop|dropped)' "$DOCKERFILE" \
  || fail "g6: the header does not record the bake drop (owner ruling 2026-12-19)"
ok "g6: bake dropped — no install layer, no HF_HOME, no bake layer; header records the drop (ruling 2026-12-19)"

# g7: the server runs streamable-http on 8000 (env or entrypoint).
grep -Eq 'MCP_TRANSPORT.*streamable-http' "$DOCKERFILE" \
  || fail "g7: MCP_TRANSPORT=streamable-http absent"
grep -Eq 'EXPOSE 8000' "$DOCKERFILE" \
  || fail "g7: EXPOSE 8000 absent"
ok "g7: MCP_TRANSPORT=streamable-http + EXPOSE 8000 (C03 AC5)"

echo "PASS: gptr-mcp Dockerfile ($checks checks)"