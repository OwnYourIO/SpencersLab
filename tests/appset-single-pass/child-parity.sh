#!/usr/bin/env bash
# AD-530 C01/C07 contract (2026/2026-12-ad-530-refactor-appset-sync-ingress,
# chunks/C01.md + chunks/C07.md): the de-inline group census + child-slice
# parity for the 11 category appsets (services/<cat>/prod/templates/appset.yaml).
#
# ROUNDS: r1 (2026-12-30) de-inlined all 11 copies + this suite. r2 (2026-12-30)
# re-homed the six blob-pinned sibling suites. r3 (2026-12-30, owner directive
# H12): the de-inline narrowed to DEV ONLY — the other ten reverted BYTE-EXACT
# to origin/main, a DELIBERATE fork (AD-542 at the time covered ten). r4
# (2026-12-30, review MAJOR-1): leg6 gained blob-equality merge attribution.
# C07 (2027-01-01, owner directive H13): the pilot EXTENDS to dev+gpu+grow —
# THREE canonical copies, EIGHT legacy (AD-542 narrows 10→8). Both new members
# are blind-de-inlinable (one merge-leg `.values` read each, no home-class dig —
# EXPLORE D.0.1/D.1), and the blob was live-redundant on both prod clusters
# (D.4). This suite now pins the THREE-canonical / EIGHT-legacy reality: every
# group table, needle and census line states which group owns which claim.
# Nothing relaxed: the eight legacy pins are origin/main byte-exactness, not
# "may be anything", and gpu/grow joined the strictest group on their merits.
#
# Pins, in AC order:
#  - AC1 (group census): `values: {{ index $ "Values" ... }}` appears in EXACTLY
#    the 8 legacy copies (presence-by-design until AD-542) and in NONE of the
#    canonical trio; each canonical element renders as the empty map
#    `values: {}` with no git-flow keys (the root self-update hop, EXPLORE
#    A.1/B.2); each legacy copy is byte-exact to the blob base (the H12/H13
#    fork proof — the eight diverge from EACH OTHER on origin/main by history:
#    comments, pins, monitoring's missing valuesObject — so uniformity is
#    per-file base-exactness, not cross-file equality).
#  - AC2: the renovate contract holds — one baseChartVersion pin line per file,
#    each inside its `# appName: base` + `# renovate: datasource=helm` pair, and
#    the manager's OWN matchStrings (read from renovate.json at run time, the
#    chart-pin-extraction-guard convention) extract the same set before and
#    after. Dev is blind at the blob-era base (the 2026-12-19 Forge-first
#    comment sits between the annotation and the pin) — that file pins
#    PRESERVATION (empty == empty), not extraction success; fixing its
#    adjacency belongs to the chart-pin-extraction-guard lane.
#  - AC3: canonical copies each carry the merge `(deepCopy .values)` leg, the
#    `default "" | fromYaml | default dict` guards, the `valuesObject:` render
#    guard, and THEIR OWN dated comment pair (why-comment + trio-scope comment;
#    dev's stamped C01/2026-12-30, gpu+grow's stamped C07/2027-01-01 — the g7
#    dated-provenance law); the legacy copies keep theirs byte-intact
#    (monitoring's missing valuesObject is the D5 latent-bug roster, untouched;
#    home's `dig ... .values` line is the AD-542 dig-class carve-out, D.6 — a
#    copy with that consumer must NOT de-inline blind).
#  - AC5: child parity — charts/base rendered with the OLD inline chain
#    (valueFiles + the blob base's real blob as valuesObject) yields a
#    byte-identical appset-charts document to the NEW chain (valueFiles only) —
#    for the TRIO that is the shipped-state D7 proof, for the eight it is the
#    standing AD-542 rollout pre-proof (no child Application manifest moves
#    either way).
#  - home carve-out status (C07): home stays LEGACY, byte-exact — the dig class
#    AD-542 must carve out (its de-inline needs dev's r1-style element-key
#    re-home first; gpu/grow needed none, D.0.1).
#
# Keying contract (H14 re-anchor, 2027-01-01 — restates what this suite
# GUARANTEES and what is RETIRED-WITH-NOTE):
#  - GUARANTEED, default keying (CHUNK_BASE unset) while PR #689 is unmerged:
#    BLOB_BASE resolves to origin/main, which is BOTH blob-era (dev unmerged)
#    AND #713-pin-era — legs 1-5 run in full, leg 6 takes its designed skip
#    while the ticket's own C02 commits move scripts/.forgejo.
#  - GUARANTEED, keyed: CHUNK_BASE=<post-#713 ref at or after the branch's
#    base-currency merge> (recorded value: 913209f76, the merge tip this chunk
#    was cut on) — all six legs run.
#  - RETIRED-WITH-NOTE: the r4-era advertised pairs CHUNK_BASE=953c63aec and
#    0babdfc3c. #713 (ee9606cdc) re-pinned six legacy copies to the forge
#    registry AFTER those refs, so their byte-comparisons against a stale
#    blob-era base are RE-PIN ARTIFACTS, not escapes (proven at the H14
#    carrier leg: every differing line is a pin/pair line). Leg1's exactness
#    message names that class when a stale key is used; do not re-verify these
#    refs as if they were contract.
#  - A mid-chunk key shows the sweep AND later rounds' comment moves, so leg 6's
#    REMOVED table tolerates the 18-space comment lines the way ADDED already
#    does; the canonical line tables pin each trio copy against BLOB_BASE
#    (key-independent), and leg 6's range ENDS at the sweep's own tip
#    (subject-locked to `^AD-530 C(01|07)` with a services/ touch — D17 ruled
#    the widening; ticket bookkeeping shares the prefix, hence the path
#    filter). When no commit in the range carries the subject, the leg falls
#    back to the worktree and the ok line names it.
#  - Merge attribution (the r3 review's MAJOR-1): a name-only range diff cannot
#    see merges at all — any range spanning a base-currency merge lists files
#    whose content the ticket merely MERGED (the AD-519 gpu-values hunk and the
#    litellm/radiance charts bumps inside this ticket's own advertised keyings,
#    once the sweep tip sits after the merges). Leg 6 therefore subtracts, from
#    its extra-files AND charts-stray sets, any flagged path whose blob at the
#    range end EQUALS its blob at origin/main (worktree-compared in the
#    fallback): merge-fed content is equal by definition, a genuine escape is
#    not, so containment strength is preserved — a real content move of a
#    protected-surface file still reddens (r4 negative control), and without a
#    resolvable origin/main NOTHING is subtracted (strict).
#  - scripts/ + .forgejo/ left leg 6's stray set: the ticket's OWN C02 commits
#    (the fan-out poll) legitimately move them post-0babdfc3c; C02's surfaces
#    are pinned by tests/argocd-fanout/* + tests/services/forgejo-push-argocd,
#    so keeping them here would redden on the ticket's own history, not on an
#    escape. charts/ stays protected (the whole ticket bans charts/ edits).
#  - Leg 5 re-keys its parity pair on the BLOB_BASE-era values file when that
#    ref moved the category's values.yaml since the capture (an unrelated
#    values change is not a child-parity break; it fires for gpu AND grow at
#    the post-#713 keyings, D.5.5); a visible note names the drift.
#
# Render method (tests/base-appset-revision/surface.sh + the blackbox header
# note): scratch copy + `helm dependency update` in the copy, never a bare
# in-tree render of a dep-carrying chart; helm lives at ~/.local/bin (AGENTS.md
# recipe). Custom-values URLs are annotation-driven and unrenderable locally
# (plan R5) — parity here is render-SHAPE parity.
#
# Run from anywhere in the worktree:
#   bash tests/appset-single-pass/child-parity.sh
#   env CHUNK_BASE=913209f76 bash tests/appset-single-pass/child-parity.sh
#     (the guaranteed keyed posture: post-#713 base-currency tip, all six legs)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
export PATH="$HOME/.local/bin:$PATH"

CANONICAL="dev gpu grow"
LEGACY="gpu-ai home infra media monitoring proxy-backup proxy-local proxy-remote"
CATS="dev gpu gpu-ai grow home infra media monitoring proxy-backup proxy-local proxy-remote"
BLOB_NEEDLE='index $ "Values"'
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }
note() { printf 'note: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/appset-single-pass-child-parity.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

command -v helm >/dev/null 2>&1 || fail "helm not on PATH (export PATH=\$HOME/.local/bin:\$PATH)"
python3 -c 'import yaml' >/dev/null 2>&1 || fail "python3 with PyYAML not available (render legs parse YAML)"

# --- base resolution ----------------------------------------------------------
# BLOB_BASE: first ref (CHUNK_BASE, else origin/main) whose DEV appset still
# carries the blob — the group-mover marker file, and the only base whose
# capture feeds the trio's parity legs. Post-merge it goes empty and the
# blob-dependent legs take their honest-skip posture (header keying contract).
BASE="${CHUNK_BASE:-}"
if [ -n "$BASE" ] && ! git rev-parse --verify --quiet "$BASE" >/dev/null; then
  fail "harness: CHUNK_BASE=$BASE does not resolve"
fi
BLOB_BASE=""
for ref in $BASE origin/main; do
  if git show "$ref:services/dev/prod/templates/appset.yaml" 2>/dev/null | grep -q "$BLOB_NEEDLE"; then
    BLOB_BASE="$ref"
    break
  fi
done
C02_CLASSES="$(git diff --name-only origin/main -- scripts/ .forgejo/ 2>/dev/null || true)"
SCOPE_BASE=""
if [ -n "$BASE" ]; then
  SCOPE_BASE="$BASE"
elif [ -n "$BLOB_BASE" ] && [ -z "$C02_CLASSES" ]; then
  SCOPE_BASE=origin/main
fi

# --- leg 1 [AC1+AC3]: three-canonical census over the 11 source copies ---------
if ! python3 - "$BLOB_BASE" <<'PY'
import re, subprocess, sys

blob_base = sys.argv[1] if len(sys.argv) > 1 else ""
canonical = "dev gpu grow".split()
legacy = "gpu-ai home infra media monitoring proxy-backup proxy-local proxy-remote".split()
BLOB = 'values: {{ index $ "Values" | default dict | toJson }}'
VALUES_LINE = re.compile(r"^ {18}values: \{\}$", re.M)
DEINLINE_COMMENT = "Must stay empty: inlining the full values doc"
TRIO_COMMENT = "Pilot trio (owner directive"
# g7 dated-provenance law: each canonical copy carries its OWN landing stamp —
# dev landed at C01/H12, gpu+grow at C07/H13 (H14 keeps dev's C01 stamp on its
# approved bytes; only its trio comment reworded, AC5).
STAMPS = {"dev": "(AD-530 C01, 2026-12-30)",
          "gpu": "(AD-530 C07, 2027-01-01)",
          "grow": "(AD-530 C07, 2027-01-01)"}
MERGE = 'merge (deepCopy $baseCustomValues) (deepCopy $serviceCustomValues) (deepCopy .values)'
GUARD = 'default "" | fromYaml | default dict'
VOBJ = 'valuesObject: {{ `{{ $mergedValues | toYaml | nindent 14 }}` }}'
HEADER = ('goTemplate: true', 'goTemplateOptions: ["missingkey=error"]')
HOME_DIG_LEGACY = '{{ `{{ dig "subDomain" .metadata.annotations.clusterName .values }}` }}'
PIN_LINE = re.compile(r'^\s*(#\s*(This is needed so renovate.*|appName: base.*|renovate: datasource=helm.*)|baseChartVersion:[ \t]*[\d.]+[ \t]*)$')
problems = []

def common_checks(path, text, is_canonical):
    if MERGE not in text:
        problems.append(f"{path}: templatePatch merge leg moved")
    if text.count(GUARD) != 2:
        problems.append(f"{path}: customValues default-dict guards moved (expected 2)")
    for h in HEADER:
        if h not in text:
            problems.append(f"{path}: go-template safety header moved ({h})")
    if path.endswith("monitoring/prod/templates/appset.yaml"):
        if VOBJ in text:
            problems.append(f"{path}: monitoring gained valuesObject (D5 bars the latent-bug fix)")
    elif VOBJ not in text:
        problems.append(f"{path}: valuesObject render guard missing")
    patch = text.split("templatePatch: |", 1)[1]
    if is_canonical:
        # canonical group: the empty map must be the ONLY .values consumer
        want_refs = 1
    elif path.endswith("home/prod/templates/appset.yaml"):
        # legacy group: the merge leg + home's own argo-url dig (origin/main
        # form) — the dig class AD-542 must carve out before home de-inlines
        want_refs = 2
        if HOME_DIG_LEGACY not in text:
            problems.append(f"{path}: home's legacy .values dig was altered, not kept (AD-542 owns the dig carve-out)")
        if re.search(r"^ {18}subDomain:", text, re.M):
            problems.append(f"{path}: the legacy home copy must not carry a static subDomain element key before its rollout leg")
    else:
        want_refs = 1
        if 'dig "subDomain"' in text:
            problems.append(f"{path}: non-home legacy copy grew the subDomain dig")
    if len(re.findall(r"\.values(?![A-Za-z])", patch)) != want_refs:
        problems.append(f"{path}: templatePatch .values reference count != {want_refs} (group rule)")

# canonical trio: de-inlined shape + own dated comment pair
for c in canonical:
    path = f"services/{c}/prod/templates/appset.yaml"
    text = open(path, encoding="utf8").read()
    if BLOB in text:
        problems.append(f"{path}: blob line survived in the CANONICAL {c} copy")
    if len(VALUES_LINE.findall(text)) != 1:
        problems.append(f"{path}: element values: {{}} line count != 1")
    for needle, label in ((DEINLINE_COMMENT, "de-inline why-comment"),
                          (TRIO_COMMENT, "trio-scope comment (H12/H13)"),
                          (STAMPS[c], "dated provenance stamp")):
        if needle not in text:
            problems.append(f"{path}: {label} missing — the invariant needs its explanation and the pilot needs its provenance ({STAMPS[c]})")
    if re.search(r"^ {18}subDomain:", text, re.M) or 'dig "subDomain"' in text:
        problems.append(f"{path}: canonical copy grew a subDomain carve-out it never needed (D.0.1: no dig class)")
    common_checks(path, text, is_canonical=True)

# legacy eight: blob shape by design + base-exactness
for c in legacy:
    path = f"services/{c}/prod/templates/appset.yaml"
    text = open(path, encoding="utf8").read()
    if text.count(BLOB) != 1:
        problems.append(f"{path}: blob line count {text.count(BLOB)}, expected exactly 1 (legacy group by design until AD-542)")
    if len(VALUES_LINE.findall(text)) != 0:
        problems.append(f"{path}: legacy copy carries a canonical values: {{}} line (not byte-exact to the blob base)")
    common_checks(path, text, is_canonical=False)
    if blob_base:
        old = subprocess.run(["git", "show", f"{blob_base}:{path}"], capture_output=True, text=True)
        new = open(path, encoding="utf8").read()
        if old.returncode != 0 or old.stdout != new:
            # H14: distinguish the retired-keying re-pin artifact from a real
            # content escape — pin-line-only differences mean the KEY predates
            # #713's forge re-pin (pure-python line compare, no git plumbing).
            old_lines = old.stdout.splitlines()
            new_lines = new.splitlines()
            diffing = set()
            for a, b in zip(old_lines, new_lines):
                if a != b:
                    diffing.update((a, b))
            diffing.update(old_lines[len(new_lines):])
            diffing.update(new_lines[len(old_lines):])
            hint = ""
            if diffing and all(PIN_LINE.search(l) for l in diffing):
                hint = (f" — every differing line is a pin/pair line: {blob_base} predates #713's forge "
                        "re-pin, this is the RETIRED-KEYING artifact (header keying contract), not an escape")
            problems.append(f"{path}: NOT byte-exact to {blob_base} (group fork violated){hint}")

if problems:
    print("\n".join(problems))
    sys.exit(1)
if blob_base:
    print("ok")
    sys.exit(0)
print("shape-only")
PY
then
  fail "leg1: the three-canonical census failed (details above)"
fi
if [ -n "$BLOB_BASE" ]; then
  ok "leg1 [AC1/AC3]: canonical trio (dev, gpu, grow — values: {}, own dated why+trio comments, single .values ref each), 8 legacy blob-by-design AND byte-exact to $BLOB_BASE, headers/merge/guards intact, home's legacy dig kept as AD-542's carve-out class"
else
  note "leg1: no blob base resolved (post-merge, CHUNK_BASE unset) — the shape half of the census ran; the byte-exactness half needs a blob-era base, e.g. CHUNK_BASE=913209f76"
  ok "leg1 [AC1/AC3, shape-only]: canonical trio, 8 legacy blob-by-design, guards intact (exactness leg skipped without a blob base)"
fi

# --- leg 2 [AC2]: the renovate pin contract — preservation across the blob base -
if [ -z "$BLOB_BASE" ]; then
  skip "leg2: no ref still carrying the dev blob (post-merge and CHUNK_BASE unset) — set CHUNK_BASE=<blob-era ref> to re-run the pin-preservation census"
else
  if ! python3 - "$BLOB_BASE" <<'PY'
import json, re, subprocess, sys

base = sys.argv[1]
cats = "dev gpu gpu-ai grow home infra media monitoring proxy-backup proxy-local proxy-remote".split()
cfg = json.load(open("renovate.json"))
mgr = [l for l in cfg.get("customManagers") or []
       if isinstance(l, dict) and l.get("description") == "Update baseChartVersion with inline renovate comment"]
if len(mgr) != 1:
    print(f"expected exactly one baseChartVersion manager leg, found {len(mgr)}")
    sys.exit(1)
# JS named-group form converted for python re at run time (never duplicated).
extract = re.compile(re.sub(r"\(\?<(?=\w)", "(?P<", mgr[0]["matchStrings"][0]))
PINLINE = re.compile(r"(?m)^[ \t]*baseChartVersion:[ \t]*([\d.]+)[ \t]*$")
problems = []
for c in cats:
    path = f"services/{c}/prod/templates/appset.yaml"
    old = subprocess.run(["git", "show", f"{base}:{path}"], capture_output=True, text=True)
    if old.returncode != 0:
        problems.append(f"{path}: base copy unreadable at {base}")
        continue
    new = open(path, encoding="utf8").read()
    o_hits = sorted({(m.group("depName"), m.group("currentValue")) for m in extract.finditer(old.stdout)})
    n_hits = sorted({(m.group("depName"), m.group("currentValue")) for m in extract.finditer(new)})
    o_pin = PINLINE.search(old.stdout)
    n_pin = PINLINE.search(new)
    if n_hits != o_hits:
        problems.append(f"{path}: extraction moved {o_hits} -> {n_hits}")
    if not o_pin or not n_pin or o_pin.group(1) != n_pin.group(1):
        problems.append(f"{path}: pin line moved {o_pin and o_pin.group(1)} -> {n_pin and n_pin.group(1)}")
    if len(PINLINE.findall(new)) != 1:
        problems.append(f"{path}: baseChartVersion pin lines {len(PINLINE.findall(new))}, expected 1")
if problems:
    print("\n".join(problems))
    sys.exit(1)
print("ok")
PY
  then
    fail "leg2: the renovate pin extraction census failed (details above)"
  fi
  ok "leg2 [AC2]: every copy's baseChartVersion pin + manager extraction unchanged vs $BLOB_BASE (1 pin line each; dev's pre-existing blindness preserved; the 8 legacy copies are trivially equal — leg1's byte-exactness is their pin; the gpu/grow pair moved to the forge pin WITH origin/main before this chunk — preservation holds against the CURRENT main)"
fi

# --- scratch: charts/base (dep-updated once; the parity harness renders it) ----
cp -a charts/base "$TMP/base"
if ! (cd "$TMP/base" && helm dependency update . >/dev/null 2>&1); then
  fail "harness: helm dependency update on the charts/base scratch copy failed"
fi
ok "harness: charts/base scratch copy fetched its dependencies (base-appset-revision method)"

# --- legs 3-5 per category: umbrella render shape, blob capture, parity ---------
for cat in $CATS; do
  svc="$TMP/umbrella-$cat"
  cp -a "services/$cat/prod" "$svc"
  if ! (cd "$svc" && helm dependency update . >/dev/null 2>&1); then
    skip "leg3[$cat]: helm dependency update could not fetch the umbrella deps here — render/parity legs skipped"
    continue
  fi
  if ! helm template "$cat" "$svc" --set domain=test.example.com --set clusterName="$cat" --set serviceName="$cat" \
      --show-only templates/appset.yaml > "$TMP/$cat-appset-new.yaml" 2>"$TMP/$cat-appset-new.err"; then
    tail -n 10 "$TMP/$cat-appset-new.err" >&2
    fail "leg3[$cat]: the umbrella appset does not render"
  fi
  if ! python3 - "$TMP/$cat-appset-new.yaml" "$cat" <<'PY'
import re, sys, yaml

path, cat = sys.argv[1], sys.argv[2]
CANONICAL = {"dev", "gpu", "grow"}
docs = [d for d in yaml.safe_load_all(open(path)) if d]
if len(docs) != 1 or docs[0].get("kind") != "ApplicationSet":
    print(f"render is not a single ApplicationSet document ({len(docs)} docs)"); sys.exit(1)
aset = docs[0]
gens = aset["spec"]["generators"]
if len(gens) != 1 or "matrix" not in gens[0]:
    print("the matrix generator shape moved"); sys.exit(1)
sub = gens[0]["matrix"]["generators"]
if len(sub) != 2 or "clusters" not in sub[0] or "list" not in sub[1]:
    print("matrix is no longer clusters x list"); sys.exit(1)
elements = sub[1]["list"]["elements"]
if len(elements) != 1:
    print(f"{len(elements)} list elements, expected 1"); sys.exit(1)
el = elements[0]
tp = aset["spec"]["templatePatch"]
MERGE = 'merge (deepCopy $baseCustomValues) (deepCopy $serviceCustomValues) (deepCopy .values)'
if MERGE not in tp:
    print("templatePatch lost the merge leg"); sys.exit(1)
allowed = {"serviceName", "ServerSideApply", "baseChartVersion", "values"}
extra = set(el) - allowed
missing = allowed - set(el)
if extra or missing:
    print(f"element keys drifted (extra {sorted(extra)}, missing {sorted(missing)}): {sorted(el)}"); sys.exit(1)
if cat in CANONICAL:
    # CANONICAL group (H12 dev + H13 gpu/grow): empty map, and the merge leg is
    # the patch's only .values consumer.
    if el.get("values") != {}:
        print(f"{cat} element values is {el.get('values')!r}, expected the empty map"); sys.exit(1)
    if len(re.findall(r"\.values(?![A-Za-z])", tp)) != 1:
        print(f"{cat} templatePatch references .values beyond the merge leg"); sys.exit(1)
else:
    # LEGACY group: the whole-doc blob rides by design until AD-542 — a
    # non-empty values map carrying the umbrella's charts:/domain keys.
    vals = el.get("values")
    if not isinstance(vals, dict) or len(vals) < 4 or "charts" not in vals or "domain" not in vals:
        print(f"legacy {cat} element is not the whole-doc blob shape ({type(vals).__name__}, {sorted(vals)[:6] if isinstance(vals, dict) else vals!r})"); sys.exit(1)
print("ok")
PY
  then
    fail "leg3[$cat]: the rendered appset element shape failed its group's assertions"
  fi
  case " $CANONICAL " in
    *" $cat "*) ok "leg3[$cat] [AC1]: CANONICAL group — appset renders, element values: {} with no git-flow keys, merge leg byte-kept" ;;
    *)         ok "leg3[$cat] [AC1]: LEGACY group — appset renders, element carries the whole-doc blob by design (until AD-542), merge leg byte-kept" ;;
  esac

  if [ -z "$BLOB_BASE" ]; then
    skip "leg4[$cat]/leg5[$cat]: no blob-era base (post-merge and CHUNK_BASE unset) — the old-chain parity has no capture source; set CHUNK_BASE=<blob-era ref> to re-fire it"
    continue
  fi
  old="$TMP/old-$cat"
  mkdir -p "$old"
  git archive "$BLOB_BASE" "services/$cat/prod" | tar -x -C "$old"
  oldsvc="$old/services/$cat/prod"
  if ! (cd "$oldsvc" && helm dependency update . >/dev/null 2>&1); then
    skip "leg4[$cat]: the blob-era umbrella could not fetch its deps here — child parity skipped for this category"
    continue
  fi
  if ! helm template "$cat" "$oldsvc" --set domain=test.example.com --set clusterName="$cat" --set serviceName="$cat" \
      --show-only templates/appset.yaml > "$TMP/$cat-appset-old.yaml" 2>"$TMP/$cat-appset-old.err"; then
    tail -n 10 "$TMP/$cat-appset-old.err" >&2
    fail "leg4[$cat]: the blob-era ($BLOB_BASE) umbrella no longer renders — base drift?"
  fi
  if ! python3 - "$TMP/$cat-appset-old.yaml" "$TMP/$cat-blob.yaml" <<'PY'
import sys, yaml

old, blob = sys.argv[1], sys.argv[2]
docs = [d for d in yaml.safe_load_all(open(old)) if d]
el = docs[0]["spec"]["generators"][0]["matrix"]["generators"][1]["list"]["elements"][0]
values = el.get("values")
if not isinstance(values, dict) or not values:
    print("the blob-era element carries no values blob — the capture proves nothing"); sys.exit(1)
yaml.safe_dump(values, open(blob, "w"))
print(f"blob keys: {len(values)}")
PY
  then
    fail "leg4[$cat]: could not capture the blob-era ($BLOB_BASE) inline blob"
  fi
  ok "leg4[$cat]: the real $BLOB_BASE values blob captured for the parity render"

  # The blob embed IS $BLOB_BASE's values doc, so the parity pair must layer it
  # over $BLOB_BASE's values file: a values change that reached the branch
  # after the capture (a base merge — AD-519's gpu hunk and #713's flip moved
  # gpu AND grow values since, D.5.5) shifts the render without moving the
  # de-inline, and would read as a D7 parity break. Both chains then render the
  # same base-era file, and the visible note says which file decided.
  VALUES_FILE="services/$cat/prod/values.yaml"
  if ! git diff --quiet "$BLOB_BASE" -- "services/$cat/prod/values.yaml"; then
    VALUES_FILE="$oldsvc/values.yaml"
    note "leg5[$cat]: $BLOB_BASE moved services/$cat/prod/values.yaml since the branch base — the parity pair keys on the base-era values file (worktree shape stays leg3's assertion)"
  fi
  if ! helm template "$cat" "$TMP/base" -f "$VALUES_FILE" --set domain=test.example.com \
      --set clusterName="$cat" --set serviceName="$cat" \
      --show-only templates/appset-charts.yaml > "$TMP/$cat-children-new.yaml" 2>"$TMP/$cat-children-new.err"; then
    tail -n 10 "$TMP/$cat-children-new.err" >&2
    fail "leg5[$cat]: charts/base does not render the child appset through the new chain"
  fi
  if ! helm template "$cat" "$TMP/base" -f "$VALUES_FILE" -f "$TMP/$cat-blob.yaml" \
      --set domain=test.example.com --set clusterName="$cat" --set serviceName="$cat" \
      --show-only templates/appset-charts.yaml > "$TMP/$cat-children-old.yaml" 2>"$TMP/$cat-children-old.err"; then
    tail -n 10 "$TMP/$cat-children-old.err" >&2
    fail "leg5[$cat]: charts/base does not render the child appset through the old (blob) chain"
  fi
  if ! diff -q "$TMP/$cat-children-new.yaml" "$TMP/$cat-children-old.yaml" >/dev/null; then
    # `|| true` inside the braces, not after the pipe: a bare `diff | head`
    # exits 1 under pipefail, which tripped errexit before fail() could print
    # its label and left the red leg as an unexplained RC=1 (AD-530 C06).
    { diff "$TMP/$cat-children-new.yaml" "$TMP/$cat-children-old.yaml" || true; } | head -n 20 >&2
    fail "leg5[$cat]: child appset renders DIFFER with and without the inline blob — D7 parity broken"
  fi
  case " $CANONICAL " in
    *" $cat "*) ok "leg5[$cat] [AC5]: the trio's parity holds — $cat's child appset is byte-identical with and without its removed blob" ;;
    *)         ok "leg5[$cat] [AC5]: AD-542 rollout pre-proof — the legacy copy's child appset is byte-identical with and without the blob (removing it moves no child)" ;;
  esac
done

# --- leg 6: scope containment — three-canonical keying + merge attribution ------
if [ -z "$SCOPE_BASE" ]; then
  skip "leg6: no sound diff base (post-merge or C02's file classes moved on this branch) — re-run with CHUNK_BASE=<post-#713 ref, e.g. 913209f76> to key the containment on the sweep's own diff"
elif [ -z "$BLOB_BASE" ]; then
  skip "leg6: no blob-era ref to key the canonical line tables against (post-merge, CHUNK_BASE unset) — set CHUNK_BASE=<blob-era ref>"
else
  # The range ENDS at the sweep's own tip rather than the worktree, and merge-fed
  # content is SUBTRACTED by blob equality against origin/main (r3 review
  # MAJOR-1): a name-only range diff cannot distinguish "the sweep touched this"
  # from "a base-currency merge brought this in" — at the delivered r3 tip both
  # then-advertised keyings proved that (services/gpu/prod/values.yaml + the
  # charts/litellm|radiance bumps, every flagged file origin/main-identical).
  # Merge-fed == equal to origin/main at the range end, BY DEFINITION; a genuine
  # escape differs and still reddens. Subject-locking is the
  # tests/argocd-fanout/behavior.sh convention, widened to C(01|07) by D17 for
  # the extension commits; when nothing in the range carries the subject, the
  # worktree fallback stands and the ok line names it.
  SWEEP_TIP="$(git log -1 --format=%H -E --grep='^AD-530 C(01|07)' "$SCOPE_BASE..HEAD" -- services/)"
  MAIN_REF="$(git rev-parse --verify --quiet origin/main 2>/dev/null || true)"
  if ! python3 - "$SCOPE_BASE" "$SWEEP_TIP" "$BLOB_BASE" "$MAIN_REF" <<'PY'
import re, subprocess, sys

base, tip, blob_base, main_ref = (list(sys.argv[1:]) + ["", "", "", ""])[:4]
tail = [tip] if tip else []
canonical = "dev gpu grow".split()
want = {f"services/{c}/prod/templates/appset.yaml" for c in
        "dev gpu gpu-ai grow home infra media monitoring proxy-backup proxy-local proxy-remote".split()}

def names(*paths):
    return subprocess.run(["git", "diff", "--name-only", base, *tail, "--", *paths],
                          capture_output=True, text=True).stdout.split()

def merge_fed(path):
    # True iff the path's content at the range end equals its origin/main blob —
    # the honest merge-attribution test (git log --follow would also list real
    # touches; equality cannot lie). Without origin/main, subtract NOTHING.
    if not main_ref:
        return False
    if tip:
        at_end = subprocess.run(["git", "rev-parse", "--quiet", "--verify", f"{tip}:{path}"],
                                capture_output=True, text=True).stdout.strip()
        at_main = subprocess.run(["git", "rev-parse", "--quiet", "--verify", f"{main_ref}:{path}"],
                                 capture_output=True, text=True).stdout.strip()
        return bool(at_end) and at_end == at_main
    return subprocess.run(["git", "diff", "--quiet", main_ref, "--", path]).returncode == 0

files = names("services/")
if not (set(files) & want):
    print(f"the keyed range {base}..{tip or 'worktree'} touches none of the 11 appsets — nothing to contain"); sys.exit(1)
extra = sorted(p for p in set(files) - want if not merge_fed(p))
if extra:
    print(f"changes outside the 11 appsets under services/: {extra}"); sys.exit(1)
stray = sorted(p for p in names("charts/") if not merge_fed(p))
if stray:
    print(f"changes outside the AD-530 scope on the protected charts/ surface: {stray}"); sys.exit(1)

# Group proofs: legacy byte-exactness is leg1's worktree check (a mid-chunk
# historical key predates H13's move and must not be judged by it); each
# canonical copy's net change against the blob base is exactly its sweep block.
if not blob_base:
    print("no blob base for the canonical line tables"); sys.exit(1)
REMOVED = (
    re.compile(r'^- {18}values: \{\{ index \$ "Values" \| default dict \| toJson \}\}$'),
    re.compile(r'^- {18}#.*$'),
    re.compile(r'^- {18}values: \{\}$'),
    re.compile(r'^-.*dig "subDomain" \.metadata\.annotations\.clusterName \.values.*$'),
)
ADDED = (
    re.compile(r'^\+ {18}#.*$'),
    re.compile(r'^\+ {18}subDomain: home-lab$'),
    re.compile(r'^\+ {18}values: \{\}$'),
    re.compile(r'^\+.*dig "subDomain" \.metadata\.annotations\.clusterName \. \}\}`.*$'),
)
for c in canonical:
    f = f"services/{c}/prod/templates/appset.yaml"
    d = subprocess.run(["git", "diff", "-U0", blob_base, *tail, "--", f], capture_output=True, text=True).stdout
    for line in d.splitlines():
        if line.startswith(("+++", "---")) or not line.startswith(("+", "-")):
            continue
        table = REMOVED if line.startswith("-") else ADDED
        if not any(rx.match(line) for rx in table):
            print(f"{f}: unexpected changed line: {line!r}"); sys.exit(1)
print("ok")
PY
  then
    fail "leg6: the sweep escaped its scope (details above)"
  fi
  if [ -n "$SWEEP_TIP" ]; then
    ok "leg6: $SCOPE_BASE..${SWEEP_TIP:0:9} (sweep tip, subject-locked on AD-530 C(01|07); origin/main-identical merge-fed content subtracted) under services/ touches only appset copies — each canonical copy's net change vs $BLOB_BASE is exactly its sweep block (legacy byte-exactness is leg1's pin), and charts/ holds no real content move at this keying"
  else
    ok "leg6: $SCOPE_BASE..worktree under services/ touches only appset copies — the canonical nets vs $BLOB_BASE are exactly the sweep blocks, legacy byte-exactness at leg1 (no AD-530 C(01|07) subject in the range — worktree fallback with the same merge-attribution filter, see the header's keying contract)"
  fi
fi

printf 'PASS: appset-single-pass child-parity checks (%d ok)\n' "$checks"
