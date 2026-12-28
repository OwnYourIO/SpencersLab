#!/usr/bin/env bash
# AD-504 C04 — the explicit revision: mechanism for charts/base
# (charts/base/templates/appset-charts.yaml).
#
# Pins: an internal charts: entry carrying revision: <branch> renders a
# generator element with revision: (no version:), and the templatePatch
# evaluates the internal branch — path: + targetRevision: <branch> +
# the values.yaml valueFile, no chart: key — with the ref: services
# source moving to the same revision (one revision per repository).
# A no-revision control still defaults to main, and no live entry carries
# both version: and revision: (D12) or version: without repository:.
# The version: mutant proves the overload is the wrong mechanism: a
# branch-valued version: flips the source to chart:.
#
# Render method (RESEARCH round 2): scratch copy + helm dependency update,
# never a bare in-tree render — charts/base fails on missing chart deps
# until its dependencies are fetched.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
export PATH="$HOME/.local/bin:$PATH"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/base-appset-revision-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
command -v helm >/dev/null 2>&1 || fail "helm not on PATH"
cp -a charts/base "$TMP/base"
(cd "$TMP/base" && helm dependency update . >/dev/null 2>&1) || fail "helm dependency update in the scratch copy failed"
ok "scratch copy of charts/base fetched its dependencies (helm dependency update)"
(cd "$TMP/base" && helm lint . >/dev/null 2>&1) || fail "helm lint on the scratch copy failed"
ok "helm lint charts/base passes on the scratch copy"
cat >"$TMP/override-revision.yaml" <<'YAML'
charts:
  hivetools:
    revision: ad-504-chore-single-coord
YAML
(cd "$TMP/base" && helm template base . -f "$TMP/override-revision.yaml" --show-only templates/appset-charts.yaml > "$TMP/render-revision.yaml") || fail "helm template with a revision: override failed"
python3 - "$TMP/render-revision.yaml" <<'PY' || fail "AC2: the revision render does not carry the generator element / templatePatch shape"
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?ms)- appName: hivetools\n(.*?)(?=^- appName: |\n  template:)", text)
if not m:
    print("no hivetools generator element in the render"); sys.exit(1)
if "revision: ad-504-chore-single-coord" not in m.group(1):
    print("hivetools element lacks revision:"); sys.exit(1)
if re.search(r"^  version:", m.group(1), re.M):
    print("hivetools element gained a version: key"); sys.exit(1)
if 'targetRevision: "{{ dig "revision" "main" . }}"' not in text:
    print("the ref: services source does not read dig revision/main"); sys.exit(1)
if '{{- if hasKey . "version" }}{{ dig "version" "main" . }}{{ else }}{{ dig "revision" "main" . }}{{ end }}' not in text:
    print("the manifest source does not branch version -> revision on hasKey version"); sys.exit(1)
if 'path: {{' not in text or 'chart.repo.path' not in text:
    print("the internal branch lost its path: source"); sys.exit(1)
if '{{- if not (hasKey . "version") }}' not in text or "- values.yaml" not in text:
    print("the internal branch lost its values.yaml valueFile gate"); sys.exit(1)
print("ok")
PY
ok "AC2: revision render — generator carries revision:, both sources read revision, internal branch keeps path: + values.yaml"
(cd "$TMP/base" && helm template base . --show-only templates/appset-charts.yaml > "$TMP/render-control.yaml") || fail "control helm template failed"
python3 - "$TMP/render-control.yaml" <<'PY' || fail "AC2 control: a no-revision render no longer defaults to main"
import re, sys
text = open(sys.argv[1]).read()
if 'targetRevision: "{{ dig "revision" "main" . }}"' not in text:
    print("ref source default moved off dig revision/main"); sys.exit(1)
if '{{ dig "revision" "main" . }}{{ end }}' not in text:
    print("manifest source default moved off dig revision/main"); sys.exit(1)
m = re.search(r"(?ms)- appName: hivetools\n(.*?)(?=^- appName: |\n  template:)", text)
if m and "revision:" in m.group(1):
    print("control element gained a revision: key without an override"); sys.exit(1)
print("ok")
PY
ok "AC2 control: no-revision render still defaults both sources to main"
cat >"$TMP/override-version.yaml" <<'YAML'
charts:
  hivetools:
    version: ad-504-chore-single-coord
YAML
(cd "$TMP/base" && helm template base . -f "$TMP/override-version.yaml" --show-only templates/appset-charts.yaml > "$TMP/render-version.yaml") || fail "mutant helm template with a version: override failed"
python3 - "$TMP/render-version.yaml" <<'PY' || fail "mutant: a branch-valued version: did not flip the source to chart:"
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?ms)- appName: hivetools\n(.*?)(?=^- appName: |\n  template:)", text)
if not m or "version: ad-504-chore-single-coord" not in m.group(1):
    print("mutant element lacks the branch-valued version: key"); sys.exit(1)
if "revision:" in m.group(1):
    print("mutant element unexpectedly carries revision:"); sys.exit(1)
if '{{- if hasKey . "version" }}\n          chart:' not in text:
    print("templatePatch no longer selects chart: on hasKey version"); sys.exit(1)
print("ok")
PY
ok "mutant: branch-valued version: flips the internal source to chart: (RESEARCH round 2) — version: is not a revision pointer"
python3 - <<'PY' || fail "AC3: a live charts: entry carries version:+revision: together, or version: without repository:"
# Line-scan the charts: block only: some values files reuse YAML anchors,
# which PyYAML rejects but helm tolerates, so a full-document parse is
# not the census instrument here.
import glob, sys
bad = []
for path in sorted(glob.glob("services/*/prod/values.yaml") + ["charts/base/values.yaml"]):
    in_charts = False
    entry = None
    keys = set()
    for line in open(path):
        if line and not line[0].isspace() and line.rstrip() == 'charts:':
            in_charts = True
            continue
        if in_charts and line and not line[0].isspace():
            if entry and 'version' in keys and 'revision' in keys:
                bad.append(f'{path}: {entry} carries both version: and revision:')
            if entry and 'version' in keys and 'repository' not in keys:
                bad.append(f'{path}: {entry} carries version: without repository:')
            in_charts = False; entry = None; keys = set(); continue
        if not in_charts or not line.strip():
            continue
        indent = len(line) - len(line.lstrip())
        if indent == 2 and ':' in line:
            if entry and 'version' in keys and 'revision' in keys:
                bad.append(f'{path}: {entry} carries both version: and revision:')
            if entry and 'version' in keys and 'repository' not in keys:
                bad.append(f'{path}: {entry} carries version: without repository:')
            entry = line.strip().split(':', 1)[0].strip().strip(chr(39) + chr(34))
            keys = set()
        elif indent == 4 and entry and ':' in line:
            keys.add(line.strip().split(':', 1)[0].strip())
    if in_charts and entry:
        if 'version' in keys and 'revision' in keys:
            bad.append(f'{path}: {entry} carries both version: and revision:')
        if 'version' in keys and 'repository' not in keys:
            bad.append(f'{path}: {entry} carries version: without repository:')
if bad:
    print(chr(10).join(bad)); sys.exit(1)
print('ok')
PY
ok "AC3: no live entry carries both version: and revision:, every live version: entry carries repository:"
printf 'PASS: base-appset-revision checks (%d ok)\n' "$checks"
