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
#   g8[AD-503 C01 AC1+AC2] gpt-researcher git pin: GPTR_RESEARCHER_VERSION
#     40-hex ARG with the git-refs annotation directly above it, installed
#     as a git+https URL at that ARG; no gpt-researcher== PyPI pin remains
#     (==0.17.1 does not exist; ==0.16.0 is unimportable); header records
#     the dual-numbering stall and the v3.8.0 -> v3.8.1 deltas.
#   g9[AD-503 C04 AC1+AC2] a build-time overlay against the pinned
#     gptr-mcp commit is applied after the clone checkout and before
#     ENTRYPOINT; the overlay carries report_type="deep", a
#     research_observer aggregating fetch_succeeded/fetch_failed, and
#     scraped_count/fetch_failed_count beside source_count.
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

# g5: fastmcp floor + gpt-researcher present in the pip line. AD-503 C01
# moves the library from a PyPI pin to a git install (g8), so this arm no
# longer pins a PyPI form or the accepted-drift header note.
grep -Eq 'fastmcp>=2\.8\.0' "$DOCKERFILE" \
  || fail "g5: no 'fastmcp>=2.8.0' install"
grep -Eq 'pip install.*gpt-researcher|gpt-researcher @ git\+' "$DOCKERFILE" \
  || fail "g5: no gpt-researcher install"
ok "g5: fastmcp>=2.8.0 + gpt-researcher install present (C03 AC5; C01 shape in g8)"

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

# g8: AD-503 C01 — the git pin replaces the PyPI pin. The annotation must
# sit on the line directly above the ARG (the renovate git-refs manager's
# parse shape, same as GPTR_MCP_VERSION in g1).
python3 - "$DOCKERFILE" <<'PY' || exit 1
import re, sys
lines = open(sys.argv[1]).read().splitlines()
arg_idx = [i for i, ln in enumerate(lines)
           if re.match(r'^ARG GPTR_RESEARCHER_VERSION=[0-9a-f]{40}$', ln)]
if len(arg_idx) != 1:
    sys.exit("FAIL: g8: expected exactly one 'ARG GPTR_RESEARCHER_VERSION=<40-hex sha>', "
             f"got {len(arg_idx)} (AD-503 C01 AC1)")
i = arg_idx[0]
if i == 0 or lines[i - 1].strip() != "# renovate: datasource=git-refs depName=assafelovic/gpt-researcher":
    sys.exit(f"FAIL: g8: the line above GPTR_RESEARCHER_VERSION is {lines[i - 1] if i else '<none>'!r}, "
             "want the git-refs renovate annotation (AD-503 C01 AC1)")
text = "\n".join(lines)
if not re.search(r'gpt-researcher @ git\+https://github\.com/assafelovic/gpt-researcher\.git@\$\{GPTR_RESEARCHER_VERSION\}', text):
    sys.exit('FAIL: g8: no git install "gpt-researcher @ git+https://github.com/assafelovic/gpt-researcher.git@${GPTR_RESEARCHER_VERSION}" (AD-503 C01 AC1)')
if "gpt-researcher==" in text:
    sys.exit("FAIL: g8: a gpt-researcher== PyPI pin remains (AD-503 C01 AC1: "
             "==0.17.1 does not exist and the git pin supersedes ==0.17.0)")
print("ok: g8: GPTR_RESEARCHER_VERSION git pin + annotation directly above, no PyPI pin (AD-503 C01 AC1)")
PY
checks=$((checks + 1))
# Header rationale (C01 AC2): the stall is dual numbering (PyPI stuck at
# 0.17.0 while GitHub reached v3.8.1) and the v3.8.1 deltas are recorded.
grep -q 'v3.8.1' "$DOCKERFILE" || fail "g8: header does not record the v3.8.1 target (C01 AC2)"
grep -qi 'pypdfium2' "$DOCKERFILE" || fail "g8: header does not record the PyMuPDF -> pypdfium2/pypdf delta (C01 AC2)"
grep -q 'max_subtopics' "$DOCKERFILE" || fail "g8: header does not record the max_subtopics constructor delta (C01 AC2)"
grep -qi 'MAX_ITERATIONS' "$DOCKERFILE" || fail "g8: header does not record the MAX_ITERATIONS hard-cap delta (C01 AC2)"
ok "g8: header records the stall rationale + v3.8.1 breaking-change deltas (AD-503 C01 AC2)"

# g9: AD-503 C04 — a build-time overlay against the pinned upstream
# commit, applied after the clone checkout and before ENTRYPOINT, carrying
# the deep/report_type + observer shape. Greps run on the overlay file,
# never on upstream server.py (which the overlay patches).
python3 - "$DOCKERFILE" <<'PY' || exit 1
import glob, os, re, sys
dockerfile = sys.argv[1]
text = open(dockerfile).read()
lines = text.splitlines()
def first_line(pat):
    hits = [i for i, ln in enumerate(lines) if re.search(pat, ln)]
    return hits[0] if hits else None
checkout = first_line(r'git checkout "\$GPTR_MCP_VERSION"')
entrypoint = first_line(r'^ENTRYPOINT')
if checkout is None:
    sys.exit("FAIL: g9: no 'git checkout \"$GPTR_MCP_VERSION\"' clone line in the Dockerfile (C04 AC2)")
if entrypoint is None:
    sys.exit("FAIL: g9: no ENTRYPOINT line in the Dockerfile (C04 AC2)")
apply_idx = [i for i, ln in enumerate(lines)
             if re.search(r'(git apply|patch -p\d|patch\s|COPY\s+.*(server\.(patch|py)|.*\.patch))', ln)
             and i > checkout]
if not apply_idx:
    sys.exit("FAIL: g9: no overlay application (git apply / patch / COPY of a server patch) "
             "after the clone checkout in the Dockerfile (C04 AC2)")
if apply_idx[0] >= entrypoint:
    sys.exit("FAIL: g9: the overlay is applied at/after ENTRYPOINT (C04 AC2: apply before it)")
base = os.path.dirname(dockerfile)
candidates = sorted(glob.glob(os.path.join(base, "server.patch"))
                   + glob.glob(os.path.join(base, "server.py"))
                   + glob.glob(os.path.join(base, "*.patch")))
if not candidates:
    sys.exit("FAIL: g9: no overlay file (server.patch / server.py / *.patch) beside the Dockerfile (C04 AC1)")
overlay = open(candidates[0]).read()
for needle in ('report_type="deep"', "research_observer", "fetch_failed",
               "scraped_count", "fetch_failed_count", "source_count"):
    if needle not in overlay:
        sys.exit(f"FAIL: g9: overlay {candidates[0]} lacks {needle!r} (C04 AC1)")
if "fetch_succeeded" not in overlay:
    sys.exit("FAIL: g9: overlay lacks fetch_succeeded aggregation (C04 AC1)")
print(f"ok: g9: overlay {candidates[0]} applied after clone checkout, before ENTRYPOINT; "
      "report_type=\"deep\" + research_observer + scraped/fetch_failed counts (AD-503 C04 AC1+AC2)")
PY
checks=$((checks + 1))

echo "PASS: gptr-mcp Dockerfile ($checks checks)"