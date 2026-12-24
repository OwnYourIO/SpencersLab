#!/usr/bin/env bash
# AD-485 C02 contract: the pipecat Dockerfile pre-installs the CPU-only
# torch wheel on its own layer ABOVE `COPY requirements.txt`, so a
# requirements.txt or bot.py edit never re-runs or re-pushes the torch
# install, and a cold build downloads ~213 MiB instead of the ~3.1 GiB
# CUDA stack the PyPI default ships (RESEARCH.md pipecat section).
#
# AC trace:
#   p1[AC1] exactly one CPU-index torch pre-install layer, pinned or
#           unpinned (Q5: pin only if the CI freeze proves unstable)
#   p2[AC2] torch layer sits above COPY requirements.txt and above the
#           `-r requirements.txt` install, as a separate RUN
#   p3[AC1] no --extra-index-url anywhere; the requirements install
#           carries no CPU-index flag (the index hosts no other package)
#   p4[AC5] apt layer, WORKDIR, non-root uid 65532, EXPOSE 7860 and
#           ENTRYPOINT byte-unchanged from the pre-chunk file
#   p5[negative control] a torch-below-COPY mutant and an
#           --extra-index-url mutant both redden the p2/p3 checks
#
# CI-primary (AC3/AC4, no docker daemon in agent sessions): on the pushed
# branch the Forgejo build-containers.yaml run must show, in `pip freeze`
# / the build log, `torch==<ver>+cpu` and zero `nvidia-*` / `triton` /
# `cuda-*` packages, and the image's /health must answer. Locally that
# leg is reported as `docker build => no-daemon, CI-deferred`, never
# faked. Regression: tests/voice-pipecat-ha/* (bot.py parity) must stay
# green — this chunk touches the Dockerfile only.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DOCKERFILE="containers/pipecat/Dockerfile"
[ -f "$DOCKERFILE" ] || { echo "fail: precondition: $DOCKERFILE is missing"; exit 1; }

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# Line number of the CPU-index torch pre-install (0 when absent).
torch_line() {
  grep -nE '^RUN pip install --no-cache-dir torch(==[0-9][^[:space:]]*\+cpu)? --index-url https://download\.pytorch\.org/whl/cpu$' "$1" \
    | head -1 | cut -d: -f1 || true
}
# True when the torch pre-install sits above COPY requirements.txt.
torch_above_copy() {
  local t c
  t=$(torch_line "$1"); c=$(grep -n '^COPY requirements\.txt \.' "$1" | head -1 | cut -d: -f1 || true)
  [ -n "$t" ] && [ -n "$c" ] && [ "$t" -lt "$c" ]
}
# True when no index flag leaks onto the requirements install.
no_index_on_requirements() {
  local line
  line=$(grep -E '^RUN pip install --no-cache-dir -r requirements\.txt' "$1" || true)
  [ -n "$line" ] && ! grep -q 'index-url' <<<"$line" && ! grep -q 'extra-index-url' <<<"$line"
}

# p1: exactly one CPU-index torch pre-install, unpinned or `torch==<ver>+cpu`.
count=$(grep -cE '^RUN pip install --no-cache-dir torch(==[0-9][^[:space:]]*\+cpu)? --index-url https://download\.pytorch\.org/whl/cpu$' "$DOCKERFILE" || true)
[ "$count" = "1" ] || fail "p1: expected exactly one CPU-index torch pre-install layer, found $count (AC1)"
ok "p1: exactly one CPU-index torch pre-install layer (AC1)"

# p2: torch layer above COPY requirements.txt and above the requirements
# install, as its own RUN — a requirements-only edit reuses its digest.
torch_above_copy "$DOCKERFILE" || fail "p2: the torch pre-install is not above 'COPY requirements.txt .' (AC2)"
t=$(torch_line "$DOCKERFILE")
r=$(grep -n '^RUN pip install --no-cache-dir -r requirements\.txt' "$DOCKERFILE" | head -1 | cut -d: -f1 || true)
[ -n "$r" ] && [ "$t" -lt "$r" ] || fail "p2: the torch pre-install is not above the '-r requirements.txt' install (AC2)"
ok "p2: torch layer above COPY requirements.txt and the requirements install, separate RUN (AC2)"

# p3: no --extra-index-url anywhere; the requirements install carries no
# index flag; the CPU index appears exactly once in the file.
grep -q 'extra-index-url' "$DOCKERFILE" && fail "p3: --extra-index-url appears — the resolver may pick the PyPI CUDA build (RESEARCH.md)"
no_index_on_requirements "$DOCKERFILE" || fail "p3: the '-r requirements.txt' install carries an index flag"
n=$(grep -c 'index-url' "$DOCKERFILE" || true)
[ "$n" = "1" ] || fail "p3: expected exactly one index-url in the Dockerfile, found $n"
ok "p3: no --extra-index-url; requirements install carries no index flag; CPU index appears once (AC1)"

# p4: the rest of the file is byte-unchanged in shape.
grep -Eq '^FROM python:3\.12-slim-bookworm$' "$DOCKERFILE" || fail "p4: base image moved off python:3.12-slim-bookworm"
grep -Eq '^WORKDIR /app$' "$DOCKERFILE" || fail "p4: WORKDIR moved off /app"
grep -q 'build-essential' "$DOCKERFILE" && grep -q 'ffmpeg' "$DOCKERFILE" \
  && grep -q 'rm -rf /var/lib/apt/lists/\*' "$DOCKERFILE" \
  || fail "p4: apt layer (build-essential + ffmpeg, cleaned in the same RUN) changed"
grep -Eq 'groupadd --system --gid 65532 pipecat' "$DOCKERFILE" \
  && grep -Eq 'useradd --system --uid 65532' "$DOCKERFILE" \
  || fail "p4: non-root uid 65532 user creation changed"
grep -Eq '^USER pipecat$' "$DOCKERFILE" || fail "p4: USER pipecat changed"
grep -Eq '^EXPOSE 7860$' "$DOCKERFILE" || fail "p4: EXPOSE 7860 changed"
grep -Eq '^ENTRYPOINT \["uvicorn", "bot:app"' "$DOCKERFILE" || fail "p4: ENTRYPOINT changed"
ok "p4: apt layer, WORKDIR, uid 65532, EXPOSE 7860 and ENTRYPOINT unchanged (AC5)"

# p5: negative controls — the order/index checks must redden on mutants.
tmp=$(mktemp -d /tmp/opencode/pipecat-mutant.XXXXXX) || fail "p5: mktemp failed"
trap 'rm -rf "$tmp"' EXIT
cp "$DOCKERFILE" "$tmp/mutant-order.sh"
# Move the torch line below COPY requirements.txt.
python3 - "$tmp/mutant-order.sh" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines(keepends=True)
torch = [l for l in lines if l.startswith('RUN pip install --no-cache-dir torch')]
assert len(torch) == 1, 'mutant fixture: torch line not found'
rest = [l for l in lines if l not in torch]
idx = next(i for i, l in enumerate(rest) if l.startswith('COPY requirements.txt'))
rest.insert(idx + 1, torch[0])
open(sys.argv[1], 'w').writelines(rest)
PY
if torch_above_copy "$tmp/mutant-order.sh"; then
  fail "p5: torch-below-COPY mutant passed the order check — the p2 pin has no teeth"
fi
cp "$DOCKERFILE" "$tmp/mutant-index.sh"
sed -i 's|^RUN pip install --no-cache-dir -r requirements\.txt|RUN pip install --no-cache-dir --extra-index-url https://download.pytorch.org/whl/cpu -r requirements.txt|' "$tmp/mutant-index.sh"
if no_index_on_requirements "$tmp/mutant-index.sh"; then
  fail "p5: --extra-index-url mutant passed the index check — the p3 pin has no teeth"
fi
grep -q 'extra-index-url' "$tmp/mutant-index.sh" || fail "p5: mutant fixture did not apply"
ok "p5: negative controls redden — torch-below-COPY and --extra-index-url mutants fail p2/p3"

printf 'PASS: pipecat checks (%d ok)\n' "$checks"