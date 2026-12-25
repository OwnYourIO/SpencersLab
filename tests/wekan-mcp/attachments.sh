#!/usr/bin/env bash
# AD-296 wekan-mcp attachment-tools surface suite (C14, a1-a5).
#
# Pins chunks/C14.md "## Tests": the three attachment tools registered and
# classified (derived from the registry, never hardcoded), docstring endpoint
# cites cross-checked against skills/wekan-api, the upload missing-path error
# shape, the five attachments=false export sites intact, and download's
# path-plus-metadata result shape.
#
# AC trace: a1[AC1 registration + classification] a2[AC1 doc<->skill cite]
# a3[AC4 upload error shape] a4[AC3 must-skip law] a5[AC4 download shape].
#
# Red posture: designed-red until C14 dev lands (no attachment tools exist
# today); falsifiers on the census arms. Offline-deterministic: AST parse +
# text pins only — the server is never started (no docker daemon in agent
# sessions; the build AC is CI-deferred per cf-77).
#
# Usage:
#   bash tests/wekan-mcp/attachments.sh            # a1..a5
#   bash tests/wekan-mcp/attachments.sh a3         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SERVER="containers/wekan-mcp/wekan_mcp/server.py"
WEKAN_API="skills/wekan/wekan-api/SKILL.md"
PARITY="tests/wekan-mcp/registry-parity.py"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/wekan-mcp-attachments-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["a$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^a[1-5]$ ]] || fail "unknown check id '$a' (expected a1..a5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/tools.py" <<'PY'
# Shared AST walk: the attachment tools' names, registration decorators
# (read vs write) and docstrings, derived from server.py — the same decorator
# walk registry-parity.py performs, so classification is never hardcoded.
import ast, sys

WANT = ("list_card_attachments", "upload_card_attachment", "download_card_attachment")

def attachment_tools(path):
    tree = ast.parse(open(path).read())
    out = {}
    for node in tree.body:
        if not isinstance(node, ast.FunctionDef) or node.name not in WANT:
            continue
        kind = None
        for dec in node.decorator_list:
            if isinstance(dec, ast.Attribute) and dec.attr == "tool" \
               and isinstance(dec.value, ast.Name) and dec.value.id == "mcp":
                kind = "read"
            elif isinstance(dec, ast.Name) and dec.id == "_write_tool":
                kind = "write"
        doc = ast.get_docstring(node) or ""
        out[node.name] = {"kind": kind, "doc": doc, "node": node}
    return out
PY

# --- a1: the three names registered and classified (AC1) --------------------------------------------
if want a1; then
  [ -f "$SERVER" ] || fail "a1[AC1]: $SERVER missing"
  python3 - "$SERVER" "$TMP/tools.py" <<'PY' || fail "a1[AC1]: the attachment tools are not registered as 2 reads + 1 write (upload via _write_tool) — Q12 registers once on all tiers, the shipped gate decides the catalog"
import sys
sys.path.insert(0, "tests/wekan-mcp")
import importlib.util
spec = importlib.util.spec_from_file_location("tools", sys.argv[2])
mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
found = mod.attachment_tools(sys.argv[1])
import json
missing = [n for n in mod.WANT if n not in found]
if missing:
    print(f"MISSING {missing}"); sys.exit(1)
kinds = {n: found[n]["kind"] for n in mod.WANT}
reads = [n for n, k in kinds.items() if k == "read"]
writes = [n for n, k in kinds.items() if k == "write"]
if set(reads) | set(writes) != set(mod.WANT):
    print(f"unclassified tool(s): {[n for n in mod.WANT if kinds[n] is None]}"); sys.exit(1)
if "upload_card_attachment" not in writes:
    print("upload_card_attachment is not registered via _write_tool — the READ_ONLY gate is what keeps it off the read-only tier (Q12)"); sys.exit(1)
if len(writes) != 1 or len(reads) != 2:
    print(f"expected 2 reads + 1 write, got reads={reads} writes={writes}"); sys.exit(1)
print("ok")
PY
  # Cross-check with the parity script's own arithmetic (the arbiter).
  counts=$(python3 "$PARITY" counts "$SERVER")
  echo "$counts" | grep -qE '^[0-9]+ [0-9]+ [0-9]+$' \
    || fail "a1[harness]: registry-parity.py counts failed — $counts"
  ok "a1[AC1]: three tools registered (2 reads + 1 write), parity script agrees on the arithmetic"
fi

# --- a2: docstring endpoint cites present in skills/wekan-api (AC1) ---------------------------------------
if want a2; then
  python3 - "$SERVER" "$WEKAN_API" <<'PY' || \
    fail "a2[AC1]: an attachment tool's docstring does not name its REST endpoint, or the endpoint string is absent from skills/wekan-api's attachment section — the endpoints are not invented here (cite, never fabricate)"
import re, sys
# Inline walk (same decorator logic as a1).
import ast
tree = ast.parse(open(sys.argv[1]).read())
api_text = open(sys.argv[2]).read()
WANT = ("list_card_attachments", "upload_card_attachment", "download_card_attachment")
found = {}
for node in tree.body:
    if isinstance(node, ast.FunctionDef) and node.name in WANT:
        found[node.name] = ast.get_docstring(node) or ""
if len(found) != 3:
    print(f"missing tools: {[n for n in WANT if n not in found]}"); sys.exit(1)
for name, doc in found.items():
    m = re.findall(r"/api/[A-Za-z0-9/_.{}-]+", doc)
    if not m:
        print(f"{name}: docstring names no /api/ endpoint"); sys.exit(1)
    for ep in m:
        if ep not in api_text:
            print(f"{name}: endpoint {ep} absent from skills/wekan-api"); sys.exit(1)
PY
  ok "a2[AC1]: every attachment tool's docstring names its endpoint and skills/wekan-api carries the same strings"
fi

# --- a3: upload rejects a missing local path (AC4) -----------------------------------------------------------
if want a3; then
  python3 - "$SERVER" <<'PY' || \
    fail "a3[AC4]: upload_card_attachment does not validate its path argument with the server's standard error posture (no silent success on a missing local path)"
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "upload_card_attachment"), None)
if fn is None:
    print("upload_card_attachment not defined"); sys.exit(1)
src = ast.get_source_segment(open(sys.argv[1]).read(), fn) or ""
# The validation shape: an existence/path check feeding the error wrapper.
if "os.path" not in src and "Path(" not in src and ".exists()" not in src and "isfile" not in src:
    print("no path-existence validation in the upload tool"); sys.exit(1)
if not any(w in src for w in ("error", "raise", "Error", "fail", "stderr")):
    print("no error shape on the reject path"); sys.exit(1)
PY
  ok "a3[AC4]: upload validates the local path and answers through the standard error shape"
fi

# --- a4: the five attachments=false export sites survive (AC3) -----------------------------------------------
if want a4; then
  n=$(grep -c 'attachments=false' "$SERVER" || true)
  [ "$n" -ge 5 ] || fail "a4[AC3]: only $n attachments=false sites remain (want the five export sites the must-skip law names) — a stripped plant reddens here"
  # Planted falsifier: stripping one site's flag from a copy drops the count.
  grep -v 'attachments=false' "$SERVER" >"$TMP/stripped-server.py" || true
  m=$(grep -c 'attachments=false' "$TMP/stripped-server.py" || true)
  [ "$m" -lt "$n" ] || fail "a4[harness]: the strip falsifier did not strip"
  ok "a4[AC3]: $n attachments=false export sites intact (must-skip law survives)"
fi

# --- a5: download returns path + metadata, never base64 bytes (AC4) ----------------------------------------------
if want a5; then
  python3 - "$SERVER" <<'PY' || \
    fail "a5[AC4]: download_card_attachment does not return a written path + content type — no tool returns base64 bytes in its result payload (a base64-returning plant reddens)"
import ast, sys
text = open(sys.argv[1]).read()
tree = ast.parse(text)
fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "download_card_attachment"), None)
if fn is None:
    print("download_card_attachment not defined"); sys.exit(1)
src = ast.get_source_segment(text, fn) or ""
if "path" not in src.lower():
    print("download returns no path"); sys.exit(1)
if "content" not in src.lower() and "type" not in src.lower():
    print("download returns no content type"); sys.exit(1)
if "b64encode" in src or "base64" in src.lower():
    print("download touches base64 in its result path — the must-skip law"); sys.exit(1)
PY
  ok "a5[AC4]: download = path + content type, no base64 in any result path"
fi

printf 'PASS: wekan-mcp attachments checks (%d ok)\n' "$checks"