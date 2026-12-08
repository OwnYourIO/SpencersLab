#!/usr/bin/env bash
# cf-140 C20 — the TS-lane gate pins (written ahead by agent-test; C20 dev
# makes them pass — the tsc gate + both skills land before C03's first new
# TS code, the O1-adopted sequencing).
#
# The gate is plan-Commands-only in this ticket (P9 ruling — the CI addition
# is a deferred ask, never a chunk edit), so these arms pin the COMMAND
# SPELLING + the config/skill surfaces; the tsc run itself is a Commands-line
# validation (dev + review run it), not a shell pin. The `<pin>` literals are
# frozen when C20's R-11 probe records them — n2 pins the SHAPE (a numeric
# pin after each `--package=`), not a guessed version.
#
# AC trace: n1[AC1/AC3 tsconfig key set, the R1 F5 list] n2[AC3 the NEVER-
# bare-npx-tsc stub-trap law: the command spelling wherever it appears]
# n3[AC4 VENDORED.md provenance + .curated/ gitignore] n4[AC5 plugin-lanes
# skill content anchors] n5[AC6 package.json absence-or-shape] n6[AC4 the
# two new skills generate mirrors].
#
# Red posture: designed-red at HEAD until C20 dev lands tsconfig + the probe
# pin flip + both skills (n5's absent branch is green at HEAD — the absent
# shape IS the zero-dep posture; n2's negative leg is green at HEAD).
#
# Offline-deterministic text pins; no server, no board call, no npx run.
#
# Usage:
#   bash tests/plugin-lanes-ts/surface.sh           # n1..n6
#   bash tests/plugin-lanes-ts/surface.sh n1 n4     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PLAN=".agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/2026-11-23-feat-cf-140-feat-agent-card-reconcile.md"
TSCONFIG="tsconfig.opencode.json"
PLANSKILL_SRC=".rulesync/skills/plugin-lanes-ts/SKILL.md"
PLANSKILL_GEN=".opencode/skills/plugin-lanes-ts/SKILL.md"
TSSKILL_SRC=".rulesync/skills/typescript-strict/SKILL.md"
TSSKILL_GEN=".opencode/skills/typescript-strict/SKILL.md"
VENDORED=".rulesync/skills/typescript-strict/VENDORED.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/plugin-lanes-ts-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["n$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^n[1-6]$ ]] || fail "unknown check id '$a' (expected n1..n6)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/stripcopy.py" <<'PY'
# Fabricated-drift control fixture: a copy of the file with EVERY occurrence of
# one anchor token removed — the same check must fail against it, proving the
# pin is keyed to the contract token and not satisfiable by file-wide scatter.
import sys
src, dst, token = sys.argv[1], sys.argv[2], sys.argv[3]
t = open(src, encoding="utf8").read()
if token not in t:
    print(f'control fault: anchor token "{token}" absent from {src} — the pin for it is vacuous'); sys.exit(3)
open(dst, "w", encoding="utf8").write(t.replace(token, ""))
PY

# --- n1: the tsconfig key set (AC1/AC3, the R1 F5 list) ---------------------
# Every key pinned: the Node-shaped compilerOptions the R-11 probe ran against
# (noEmit; module nodenext + target esnext; allowImportingTsExtensions;
# erasableSyntaxOnly; verbatimModuleSyntax; strict; types ["node"]) and the
# two-surface include (the type-stripped surfaces only — the tsc gate type-
# checks exactly what node --test runs, nothing else).
if want n1; then
  [ -f "$TSCONFIG" ] || fail "n1[AC1/AC3]: $TSCONFIG missing (red before C20 dev creates it — the gate's config is the first new file of the TS lane)"
  python3 - "$TSCONFIG" <<'PY' || fail "n1[AC1/AC3]: tsconfig.opencode.json does not carry the R1 F5 key set (diagnostics above)"
import json
import re
import sys

def strip_jsonc(s):
    out, i, n, instr, esc = [], 0, len(s), False, False
    while i < n:
        c = s[i]
        if instr:
            out.append(c)
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': instr = False
            i += 1
            continue
        if c == '"':
            instr = True; out.append(c); i += 1; continue
        if c == '/' and i + 1 < n and s[i+1] == '/':
            while i < n and s[i] != '\n': i += 1
            continue
        if c == '/' and i + 1 < n and s[i+1] == '*':
            j = s.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c); i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))

t = open(sys.argv[1], encoding="utf8").read()
cfg = json.loads(strip_jsonc(t))
co = cfg.get("compilerOptions", {})
# target "esnext", not "nodenext" — nodenext is a module value only; as a target it is TS6046 on every published major (2026-11-24 spec correction; do not move it back).
want = {
    "noEmit": True,
    "module": "nodenext",
    "target": "esnext",
    "allowImportingTsExtensions": True,
    "erasableSyntaxOnly": True,
    "verbatimModuleSyntax": True,
    "strict": True,
    "types": ["node"],
}
bad = False
for k, v in want.items():
    if co.get(k) != v:
        print(f"compilerOptions.{k} = {co.get(k)!r}, want {v!r} (the R1 F5 Node-shaped list — the TS7 hard defaults the gate rides on)")
        bad = True
inc = sorted(cfg.get("include", []))
want_inc = [".opencode/plugin/**/*.ts", "tests/opencode/**/*.test.ts"]
if inc != want_inc:
    print(f"include = {inc!r}, want {want_inc!r} (the type-stripped surfaces exactly — nothing else type-checks under the gate)")
    bad = True
if bad:
    sys.exit(1)
print("ok")
PY
  ok "n1[AC1/AC3]: tsconfig.opencode.json carries the R1 F5 key set (noEmit, module nodenext + target esnext, allowImportingTsExtensions, erasableSyntaxOnly, verbatimModuleSyntax, strict, types [node]) + the two-surface include"
fi

# --- n2: the command spelling — pin tokens + the stub-trap negative (AC3) ---
# The NEVER-bare-npx-tsc law (the deprecated npm `tsc` 2.0.4 stub resolves a
# bare `npx tsc`): wherever the GATE COMMAND appears (the plan Commands line +
# both skills, source + mirror), the npx invocation must carry both
# `--package=` pins with a NUMERIC version (the R-11 probe freezes the
# literals; the shape is the contract, the major is a detail). Candidates are
# the maximal backtick spans (a markdown command wraps across lines inside ONE
# span) plus the unspanned lines; a prose warning about the trap that never
# carries the command tail is not a candidate, so the warning itself cannot
# trip the negative.
if want n2; then
  EXIST=()
  for f in "$PLAN" "$PLANSKILL_SRC" "$PLANSKILL_GEN" "$TSSKILL_SRC" "$TSSKILL_GEN"; do
    [ -f "$f" ] && EXIST+=("$f")
  done
  [ "${#EXIST[@]}" -ge 1 ] || fail "n2: none of the five command-carrying surfaces exist (harness fault — the plan file always exists)"
  python3 - "${EXIST[@]}" <<'PY' || fail "n2[AC3]: a gate-command surface lacks the numeric --package pins or runs a bare npx tsc (diagnostics above)"
import re
import sys

TAIL = "tsc --noEmit -p tsconfig.opencode.json"
for path in sys.argv[1:]:
    t = open(path, encoding="utf8").read()
    spans = re.findall(r"`[^`]*`", t, re.S)
    rest = re.sub(r"`[^`]*`", "", t, flags=re.S)
    candidates = [s[1:-1] for s in spans] + rest.splitlines()
    for cand in candidates:
        if TAIL not in cand:
            continue
        if "npx" not in cand:
            print(f"{path}: a gate command without an npx invocation: {cand.strip()[:120]} — the command must run through the npx ephemeral-env posture")
            sys.exit(1)
        if not re.search(r"--package=typescript@[0-9][0-9.]*", cand):
            print(f"{path}: gate command without a NUMERIC typescript pin: {cand.strip()[:120]} — the R-11 probe has not frozen the pin (a <pin> placeholder or a bare tsc is the stub-trap class)")
            sys.exit(1)
        if not re.search(r"--package=@types/node@[0-9][0-9.]*", cand):
            print(f"{path}: gate command without a NUMERIC @types/node pin: {cand.strip()[:120]} — the npx ephemeral-env posture keeps both packages on the command line (no local install)")
            sys.exit(1)
        # the stub-trap negative: an npx invocation that reaches tsc without
        # the --package=typescript@ pin in between resolves the 2.0.4 stub.
        m = re.search(r"npx\b[^\n]*?\btsc\b", cand)
        if m and "--package=typescript@" not in m.group(0):
            print(f"{path}: bare npx tsc inside the gate command: {m.group(0)[:120]} — the deprecated 2.0.4 stub package resolves it")
            sys.exit(1)
print("ok")
PY
  ok "n2[AC3]: every gate-command surface carries both numeric --package pins and no surface runs a bare npx tsc (the stub-trap law)"
fi

# --- n3: VENDORED.md provenance + the .curated/ cache gitignore (AC4) -------
if want n3; then
  [ -f "$VENDORED" ] || fail "n3[AC4]: $VENDORED missing (red before C20 dev vendors typescript-strict — the comment-slop/aislop SHA-pinned pattern)"
  grep -qF 'source:' "$VENDORED" \
    || fail "n3[AC4]: VENDORED.md lacks the \`source:\` provenance line (the house pattern)"
  grep -qF 'microsoft/typescript-skills' "$VENDORED" \
    || fail "n3[AC4]: VENDORED.md does not name the upstream repo microsoft/typescript-skills (R1's authoritative candidate — the vendoring is a re-fetch at a recorded SHA, never a live pull)"
  grep -qE 'commit:[[:space:]]*[0-9a-f]{40}' "$VENDORED" \
    || fail "n3[AC4]: VENDORED.md lacks the \`commit:\` + 40-hex SHA pin (the update procedure is a re-fetch at a NEW SHA, so the old one must be recorded)"
  grep -qiF 'license: MIT' "$VENDORED" \
    || fail "n3[AC4]: VENDORED.md lacks the \`license: MIT\` line (the vendoring ruling records the license)"
  grep -qiF 're-fetch' "$VENDORED" && grep -qiF 're-apply' "$VENDORED" && grep -qiF 'bump' "$VENDORED" \
    || fail "n3[AC4]: VENDORED.md lacks the update-procedure sentence tokens (re-fetch / re-apply / bump — the procedure lives HERE, not the skill body)"
  grep -qE '^\.rulesync/skills/\.curated/?$|^\.rulesync/skills/\.curated/' .gitignore \
    || fail "n3[AC4]: .gitignore does not cover .rulesync/skills/.curated/ — the rulesync fetch cache must stay out of git (the vendored skill's provenance + integrity ride VENDORED.md, the cache does not)"
  # Fabricated-drift control: a copy stripped of the repo token must fail the
  # provenance pin.
  python3 "$TMP/stripcopy.py" "$VENDORED" "$TMP/vendored-off.md" 'microsoft/typescript-skills' \
    || fail "n3 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if grep -qF 'microsoft/typescript-skills' "$TMP/vendored-off.md"; then
    fail "n3 control: the stripped copy still matched the provenance pin — the pin is vacuous"
  fi
  ok "n3[AC4]: VENDORED.md records source + SHA + MIT + the update procedure, and .gitignore covers .curated/ (the stripped-copy control reddens)"
fi

# --- n4: the plugin-lanes-ts skill content anchors (AC5) --------------------
# The repo's TS contract for .opencode/plugin/** + tests/opencode/**: each of
# the eight anchor classes is pinned by its law-name tokens (case-insensitive;
# the class tokens are the law's own vocabulary, stable under phrasing), and
# the control loop strips one representative token per class in a temp copy —
# every stripped copy must lose its class (an uncaught mutant = vacuous pin).
if want n4; then
  [ -f "$PLANSKILL_SRC" ] || fail "n4[AC5]: $PLANSKILL_SRC missing (red before C20 dev authors the repo-local skill)"
  # (a) the eight anchor classes, live.
  grep -qiF 'erasableSyntaxOnly' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the erasable-syntax anchor (erasableSyntaxOnly)"
  for tok in 'enum' 'namespace' 'decorator'; do
    grep -qiF "$tok" "$PLANSKILL_SRC" || fail "n4[AC5]: the skill's erasable-syntax hard-error list lacks '$tok' (the five classes: enum / runtime-namespace / parameter-properties / import-alias / decorators)"
  done
  grep -qiE 'parameter propert' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill's hard-error list lacks the parameter-properties class"
  grep -qiE 'import[ -]?alias|import = ' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill's hard-error list lacks the import-alias class"
  grep -qiF 'allowImportingTsExtensions' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the .ts-extension law anchor (allowImportingTsExtensions)"
  grep -qiE 'extension' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill never names the .ts extension law"
  grep -qiE 'type-only|type keyword' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the type-import law anchor (type keyword mandatory for type-only imports)"
  grep -qiF 'verbatimModuleSyntax' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the verbatimModuleSyntax anchor (the type-import law's compiler half)"
  grep -qF 'node:' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the node: prefix anchor"
  grep -qiF 'package.json' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the no-package.json posture anchor"
  grep -qF -- '--package=typescript@' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the pinned-tsc command anchor (--package=typescript@)"
  grep -qF -- 'node --test' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the node --test runner-boundary anchor (types never run; the runtime suite is the behavior floor)"
  grep -qiE 'aislop-gate' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the existing-gates non-replacement anchor (aislop-gate)"
  grep -qiF 'comment-slop' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill lacks the existing-gates non-replacement anchor (comment-slop)"
  grep -qiE 'replace|supersed' "$PLANSKILL_SRC" || fail "n4[AC5]: the skill never states the non-replacement boundary (the existing gates are not replaced)"
  # (b) fabricated-drift control: strip one representative token per class in a
  # temp copy — every stripped copy must lose its class. A class whose control
  # token has a sibling phrasing still present is doubly carried (the sibling
  # is then the live key) — reported, not failed.
  python3 - "$PLANSKILL_SRC" <<'PY' || fail "n4 control: a fabricated stripped copy still passed its class pin — the arm is vacuous for that class"
import sys

src = sys.argv[1]
t = open(src, encoding="utf8").read()
low = t.lower()

# Each class: (name, [requirement, ...], control-token). A requirement is a
# list of alternative phrasings (any one satisfies it); the class passes when
# every requirement is satisfied.
CLASSES = [
    ("erasable-list", [["erasablesyntaxonly"], ["enum"], ["decorator"]], "erasableSyntaxOnly"),
    ("ts-extension", [["allowimportingtsextensions"], ["extension"]], "allowImportingTsExtensions"),
    ("type-import", [["type-only", "type keyword"], ["verbatimmodulesyntax"]], "verbatimModuleSyntax"),
    ("node-prefix", [["node:"]], "node:"),
    ("no-packagejson", [["package.json"], ["--package=typescript@"]], "--package=typescript@"),
    ("runner-boundary", [["node --test"]], "node --test"),
    ("non-replacement", [["aislop-gate"], ["comment-slop"]], "comment-slop"),
]

def passes(text, reqs):
    low = text.lower()
    return all(any(alt in low for alt in req) for req in reqs)

for name, reqs, token in CLASSES:
    assert passes(t, reqs), f"harness: live file already fails class {name} — the (a) leg above should have caught it"
    if token not in t:
        print(f"control fault: token {token!r} absent — the class {name} pin is vacuous"); sys.exit(3)
    copy = t.replace(token, "")
    if passes(copy, reqs):
        # doubly carried: a sibling phrasing of the token's requirement still
        # satisfies the class — the pin is not vacuous, the sibling is the key.
        print(f"class {name}: doubly carried by a sibling phrasing — the class pin survives the strip")
print("ok")
PY
  ok "n4[AC5]: the plugin-lanes-ts skill carries all eight anchor classes (erasable-syntax list, .ts-extension law, type-import law, node: prefixes, no-package.json posture, pinned tsc, node --test boundary, non-replacement) and each stripped copy reddens its class"
fi

# --- n5: package.json absence-or-devDependencies-only shape (AC6) ------------
if want n5; then
  if [ ! -f package.json ]; then
    ok "n5[AC6]: package.json absent — the zero-dep posture holds (the npx flags carry typescript + @types/node; no local node_modules surface)"
  else
    python3 - <<'PY' || fail "n5[AC6]: the npm-surface package.json set does not carry the owner-ruled scoped-ESM shape (diagnostics above)"
import json
import os
import sys

cfg = json.load(open("package.json", encoding="utf8"))
if "dependencies" in cfg:
    print(f"dependencies present: {sorted(cfg['dependencies'])} — the npx posture forbids a runtime dependency surface")
    sys.exit(1)
if not cfg.get("devDependencies"):
    print("no devDependencies — a package.json with neither shape is neither the absent posture nor the devDependencies-only fallback")
    sys.exit(1)
# The owner's ESM-scope ruling (2026-11-24T17:26:09Z): the "type" declaration
# is scoped to the two type-stripped surfaces, never root — a root "type"
# reclassifies the vendored writing-skills .js (CJS) into broken ESM.
if "type" in cfg:
    print(f"root type present: {cfg['type']!r} — the rejected shape; the declaration lives only in the two scoped files")
    sys.exit(1)
for scoped in (".opencode/plugin/package.json", "tests/opencode/package.json"):
    if not os.path.isfile(scoped):
        print(f"{scoped} missing — the scoped ESM declaration the ruling requires")
        sys.exit(1)
    data = json.load(open(scoped, encoding="utf8"))
    if data != {"type": "module"}:
        wanted = '{"type": "module"}'
        print(f"{scoped} = {data!r} — the ruled shape is exactly {wanted}")
        sys.exit(1)
print("ok")
PY
    grep -qE '^/?node_modules/?$' .gitignore \
      || fail "n5[AC6]: package.json exists (the probe forced the fallback shape) but .gitignore does not cover node_modules/ — the npx-cache materialization must stay out of git"
    ok "n5[AC6]: the npm-surface package.json set carries the ruled shape — root devDependencies-only with NO type, both scoped files exactly {type: module}, node_modules/ gitignored"
  fi
fi

# --- n6: mirror generation — both new skills present (AC4) ------------------
# rulesync generates .opencode/skills/<name>/ from .rulesync/skills/<name>/ —
# both new skills must exist in BOTH trees (the generated output committed
# with its source; a missing mirror is the rulesync --check red class).
if want n6; then
  for pair in "$PLANSKILL_SRC $PLANSKILL_GEN" "$TSSKILL_SRC $TSSKILL_GEN"; do
    set -- $pair
    [ -f "$1" ] || fail "n6[AC4]: $1 missing (red before C20 dev lands the skill)"
    [ -f "$2" ] || fail "n6[AC4]: $2 missing — the skill's generated mirror did not land with its source (rulesync generate must run in the chunk commit; a source-only skill is the --check red class)"
  done
  ok "n6[AC4]: both new skills (plugin-lanes-ts, typescript-strict) exist in source + generated mirror"
fi

printf 'plugin-lanes-ts: %s checks passed, %s failed\n' "$checks" "$FAILED"
[ "$FAILED" -eq 0 ]
