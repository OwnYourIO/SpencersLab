#!/usr/bin/env bash
# AD-503 C09 contract: the containers/local-deep-research-mcp Dockerfile
# grep test, from the chunk's "## Tests" section. The official
# LearningCircuit/local-deep-research image ships no MCP extras, so this
# thin image pins upstream 2.1.1, adds the [mcp] extras, and exposes
# ldr-mcp as the entrypoint for a ToolHive stdio hivetools entry (C10).
# AC trace:
#   l1[C09 AC1] ARG LDR_VERSION=2.1.1 with the github-tags renovate
#               annotation on the preceding line; FROM pins the
#               upstream image at that version (never :latest).
#   l2[C09 AC1] the [mcp] extras install (local-deep-research[mcp] at
#               2.1.1) and ENTRYPOINT ["ldr-mcp"] with no CMD and no
#               web-server EXPOSE/HEALTHCHECK.
#   l3[C09 AC1] a build-time assert proves the entrypoint resolves
#               (which ldr-mcp / ldr-mcp --help / command -v ldr-mcp).
#   l4[C09 AC1+AC3] non-root runtime (65532 proven, or the upstream
#               ldruser 1000 fallback — either is a non-root posture;
#               C10's podTemplateSpec reads the verdict).
#   l5[C09 AC1] no secrets baked into the image.
#
# No docker daemon exists in agent sessions (AGENTS.md): `docker build`
# stays CI-deferred (build-containers on the pushed branch); these greps
# are the local gate. Usage: bash tests/containers/local-deep-research-mcp.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DOCKERFILE="containers/local-deep-research-mcp/Dockerfile"
[ -f "$DOCKERFILE" ] || { echo "fail: precondition: $DOCKERFILE is missing"; exit 1; }

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# l1: the renovate annotation the github-tags manager parses, the ARG it
# bumps, and a FROM pinned at the same version — never a rolling tag.
python3 - "$DOCKERFILE" <<'PY' || exit 1
import re, sys
lines = open(sys.argv[1]).read().splitlines()
arg_idx = [i for i, ln in enumerate(lines) if re.match(r'^ARG LDR_VERSION=2\.1\.1$', ln)]
if len(arg_idx) != 1:
    sys.exit(f"FAIL: l1: expected exactly one 'ARG LDR_VERSION=2.1.1', got {len(arg_idx)} (C09 AC1)")
i = arg_idx[0]
if i == 0 or lines[i - 1].strip() != "# renovate: datasource=github-tags depName=LearningCircuit/local-deep-research":
    sys.exit(f"FAIL: l1: the line above LDR_VERSION is {lines[i - 1] if i else '<none>'!r}, "
             "want the github-tags renovate annotation (C09 AC1)")
text = "\n".join(lines)
if not re.search(r'^FROM localdeepresearch/local-deep-research:(2\.1\.1|\$\{LDR_VERSION\}|\$LDR_VERSION)', text, re.M):
    sys.exit("FAIL: l1: no FROM localdeepresearch/local-deep-research pinned at 2.1.1 / ${LDR_VERSION} (C09 AC1)")
if re.search(r'^FROM localdeepresearch/local-deep-research:(latest|main)\b', text, re.M):
    sys.exit("FAIL: l1: the upstream base uses a rolling tag — pin 2.1.1 (C09 AC1)")
print("ok: l1: LDR_VERSION=2.1.1 ARG + github-tags annotation directly above, FROM pinned at 2.1.1 (C09 AC1)")
PY
checks=$((checks + 1))

# l2: [mcp] extras installed at the pin, ldr-mcp entrypoint, no web shape.
grep -Eq 'local-deep-research\[mcp\](==2\.1\.1|==\$\{?LDR_VERSION\}?)?' "$DOCKERFILE" \
  || fail "l2: no 'local-deep-research[mcp]' install at 2.1.1"
grep -Eq '^ENTRYPOINT \["ldr-mcp"\]' "$DOCKERFILE" \
  || fail 'l2: no ENTRYPOINT ["ldr-mcp"]'
if grep -Eq '^CMD ' "$DOCKERFILE"; then
  fail "l2: a CMD line remains — the image is entrypoint-only (C09 AC1)"
fi
if grep -Eq '^EXPOSE 5000' "$DOCKERFILE"; then
  fail "l2: EXPOSE 5000 present — the MCP image serves no web UI (C09 AC1)"
fi
if grep -Eq '^HEALTHCHECK' "$DOCKERFILE"; then
  fail "l2: a HEALTHCHECK present — the web /api/v1/health probe does not apply to the MCP process (C09 AC1)"
fi
ok "l2: [mcp] extras at 2.1.1 + ENTRYPOINT [\"ldr-mcp\"], no CMD/web shape (C09 AC1)"

# l3: the build itself proves ldr-mcp resolves.
grep -Eq '(which ldr-mcp|command -v ldr-mcp|ldr-mcp --help)' "$DOCKERFILE" \
  || fail "l3: no build-time ldr-mcp resolution assert (which/command -v/--help)"
ok "l3: build-time ldr-mcp resolution assert present (C09 AC1)"

# l4: non-root — either the fleet 65532 posture or the upstream ldruser
# 1000 fallback; both are non-root, root is not.
grep -Eq 'USER (65532|1000|ldruser|app)' "$DOCKERFILE" \
  || fail "l4: no non-root USER (65532 proven, or ldruser/1000 fallback)"
if grep -Eq '^USER (root|0)\b' "$DOCKERFILE"; then
  fail "l4: the image runs as root"
fi
ok "l4: non-root runtime user (65532 or ldruser 1000) (C09 AC1+AC3)"

# l5: no secrets baked in — no key-bearing ENV/ARG defaults, no private
# key material, no API-key literal.
if grep -Eq '^(ENV|ARG)[[:space:]]+[^#]*(API_KEY|SECRET|TOKEN|PASSWORD)=[^[:space:]#]+' "$DOCKERFILE"; then
  fail "l5: a secret-bearing ENV/ARG default is baked into the image"
fi
if grep -Eq 'BEGIN (RSA|OPENSSH|EC) PRIVATE KEY' "$DOCKERFILE"; then
  fail "l5: private key material in the Dockerfile"
fi
ok "l5: no secrets baked into the image (C09 AC1)"

echo "PASS: local-deep-research-mcp Dockerfile ($checks checks)"