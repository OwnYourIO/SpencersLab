#!/usr/bin/env bash
# feat-gpu-hw-exporters C05 — device-plugin capacity-hygiene note contract
# (chunks/C05.md "Tests", AC2-AC5, DECISIONS D13/D16/D17; the
# tests/notes/radiance-host-tuning.sh shape).
#
# The doc under contract: .agents/notes/2026-12-05-gpu-device-plugin-capacity.md
# (NEW in C05, designed-RED until dev lands it). Grounded posture: the repo
# home is ALREADY clean (cf-160 C01 retired the external entry at commit
# 21784f48c), so the leftover 1.31.0.9 DaemonSet is an ArgoCD orphan and its
# prune is an owner cluster leg; the W7900 pool-absence is CHARACTERIZED with
# the cf-161 C04 pre-rule quoted and the lspci closure receipt left OPEN.
#
# The anti-fiction arms run LIVE, in the suite: the rocm/k8s-device-plugin
# services/ greps, the versionless internal amd-gpu entry parse, the claim
# strings and the zero-bare-claims sweep — drift since planning reddens
# here, not in prose. Commit-hash citations resolve against git objects.
#
# Run from the repo root:
#   bash tests/notes/gpu-device-plugin-capacity.sh        # T1..T5
#   bash tests/notes/gpu-device-plugin-capacity.sh T2     # subset
#   DPC_NOTE=/tmp/probe.md bash tests/notes/gpu-device-plugin-capacity.sh T1
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

NOTE="${DPC_NOTE:-.agents/notes/2026-12-05-gpu-device-plugin-capacity.md}"
PLAN=".agents/plans/2026/2026-12-feat-gpu-hw-exporters"
DECISIONS="$PLAN/DECISIONS.md"
GPU_VALS="services/gpu/prod/values.yaml"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4 5; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown test id '$a' (expected T1..T5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$DECISIONS" ] || fail "prerequisite: $DECISIONS missing"

# ---------------------------------------------------------------------------
# T1: four section headings, posture + provenance up top; cited commit
#     hashes resolve as real commits (fabricated-sha fixture reddens).
# ---------------------------------------------------------------------------
if want t1; then
  [ -f "$NOTE" ] || fail "T1: $NOTE missing — C05 (the capacity-hygiene note) is not implemented (designed-RED until dev lands it)"
  rc=0
  python3 - "$NOTE" "$DECISIONS" <<'PY' || rc=$?
import re, subprocess, sys

doc = open(sys.argv[1]).read()
decisions = open(sys.argv[2]).read()

SECTIONS = ["PRUNE-OWNER-LEG", "EXPECTED-CAPACITY", "W7900-CHARACTERIZATION", "LAW"]
REQUIRED_COMMITS = ("21784f48c", "89cda4cd1")  # cf-160 C01 (entry retired), cf-161 C04 (ids row)

def git_commit(sha):
    return subprocess.run(["git", "cat-file", "-e", f"{sha}^{{commit}}"],
                          capture_output=True).returncode == 0

def resolve_shas(text):
    """Every `commit <hex7-40>` citation must resolve as a real commit —
    provenance is evidence, not vibes."""
    errs = []
    for m in re.finditer(r"(?i)commit[ \t]+[`\"']?([0-9a-f]{7,40})", text):
        sha = m.group(1)
        if not git_commit(sha):
            errs.append(f"commit {sha}: names no commit in this repository (fabricated or wrong-repo provenance)")
    return errs

# Three-state probe: the real cf-160 sha greens the resolver, a fabricated
# sha reddens the SAME code path.
if resolve_shas("retired by cf-160 C01, commit 21784f48c"):
    sys.exit("T1 machinery broken: the real cf-160 commit failed its own resolver (always-red)")
if not resolve_shas("cites commit deadbeef9 as authority"):
    sys.exit("T1 machinery broken: a fabricated commit resolved (teeth dead — vacuous resolver)")

heads = [ln for ln in doc.splitlines() if re.match(r"^#{1,6}\s", ln)]
errs = [f"section token {tok} has no markdown heading (the four C05 sections are contract tokens)"
        for tok in SECTIONS if not any(tok in h for h in heads)]

head_window = "\n".join(doc.splitlines()[:40])
for pat, what in (
    (r"(?i)owner[- ]executed|owner runs|owner-execution|owner cluster leg", "the owner-executed posture"),
    (r"(?i)read[- ]only", "the read-only law"),
    (r"(?i)argocd[- ]only|never kubectl apply from this repo|zero cluster-mutating", "the ArgoCD-only posture"),
    (r"2026-12-feat-gpu-hw-exporters", "the ticket-folder provenance"),
    (r"(?i)cf-160", "the cf-160 C01 provenance"),
    (r"(?i)cf-161", "the cf-161 C04 provenance"),
):
    if not re.search(pat, head_window):
        errs.append(f"first ~40 lines miss {what} (C05 AC2: posture + provenance up top)")
for sha in REQUIRED_COMMITS:
    if sha not in doc:
        errs.append(f"provenance never cites commit {sha} by hash (cf-160 C01 retirement / cf-161 C04 row — the grounded facts pin by hash)")
errs += resolve_shas(doc)
if not re.search(r"(?<![0-9A-Za-z.\-])D1[3-7]\b", doc):
    errs.append("the note cites none of the D13-D17 rulings it rests on (provenance block)")
dset = {int(m.group(1)) for m in re.finditer(r"(?m)^\s*-?\s*\*\*D(\d+)\b", decisions)}
for m in re.finditer(r"(?<![0-9A-Za-z.\-])D(\d+)\b", doc):
    line = doc[doc.rfind("\n", 0, m.start()) + 1: m.start()]
    if re.search(r"cf-\d+", line):
        continue
    if int(m.group(1)) not in dset:
        errs.append(f"D{m.group(1)}: no entry in the ticket DECISIONS.md (stale pointer)")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T1: the note's structure/provenance contract is violated (C05 AC2 — diagnostics above)"
  ok "T1: four section tokens exist as headings, posture + provenance sit in the first 40 lines, commits 21784f48c/89cda4cd1 are cited AND resolve as real commits (resolver proven: real-green, fabricated-red), D13-D17 cites resolve against DECISIONS"
fi

# ---------------------------------------------------------------------------
# T2: the repo-clean claim, LIVE (anti-fiction arm): greps, entry shape,
#     DS names, claim strings, and the zero-bare-claims sweep all re-run in
#     this suite — drift since the replan round reddens here.
# ---------------------------------------------------------------------------
if want t2; then
  [ -f "$NOTE" ] || fail "T2: $NOTE missing (designed-RED until dev lands the note)"
  rc=0
  python3 - "$NOTE" "$GPU_VALS" <<'PY' || rc=$?
import re, subprocess, sys, yaml

note = open(sys.argv[1]).read()
vals_text = open(sys.argv[2]).read()

def entry_shape(vals_text, label):
    """The charts.amd-gpu entry must be versionless/internal (cf-160 C01)."""
    doc = yaml.safe_load(vals_text)
    entry = (doc.get("charts") or {}).get("amd-gpu")
    if entry is None:
        return [f"{label}: charts.amd-gpu entry ABSENT from services/gpu/prod/values.yaml"]
    if "version" in entry or "repository" in entry:
        return [f"{label}: charts.amd-gpu entry carries external keys {sorted(entry)} — the internal versionless git-path shape is what makes the orphan DS repo-orphaned"]
    return []

def bare_claim_sweep(text_by_file):
    """Live bare 'amd.com/gpu: <n>' claim lines (quoted or bare, comments and
    the claim-name's own dash-suffixed pools excluded) — must be ZERO:
    nothing may claim the bare pool (C05 blast-radius guard)."""
    hits = []
    for path, text in text_by_file.items():
        for i, ln in enumerate(text.splitlines(), 1):
            if ln.lstrip().startswith("#"):
                continue
            if re.match(r'^\s*["\']?amd\.com/gpu["\']?:\s*["\']?[0-9]+["\']?\s*$', ln):
                hits.append(f"{path}:{i}: {ln.strip()}")
    return hits

# --- live repo facts (the D16 claim) ---
grep = subprocess.run(["grep", "-rn", "rocm/k8s-device-plugin", "services/"],
                      capture_output=True, text=True)
if grep.stdout.strip():
    sys.exit(f"T2: services/ names rocm/k8s-device-plugin again — the repo-clean claim is DEAD, the note's premise is false:\n{grep.stdout[:400]}")
if entry_shape(vals_text, "values"):
    sys.exit("T2: " + "; ".join(entry_shape(vals_text, "values")))
for claim in ('amd.com/gpu-r9700: "2"', 'amd.com/gpu-w7900: "1"'):
    if claim not in vals_text:
        sys.exit(f"T2: claim string {claim!r} no longer exists in services/gpu/prod/values.yaml — the note's cite-by-string drift broke (cite-by-line is banned; strings are the contract)")

# --- live bare-claim sweep across charts/ + services/ yaml (git-tracked) ---
tracked = subprocess.run(["git", "ls-files", "charts", "services"], capture_output=True, text=True).stdout.splitlines()
manifests = {p: open(p, encoding="utf-8", errors="replace").read() for p in tracked if p.endswith((".yaml", ".yml", ".tpl"))}
# Teeth first: the sweep must SEE a planted claim line and pass a clean corpus.
if bare_claim_sweep({"f-clean.yaml": 'limits:\n  amd.com/gpu-r9700: "2"\n'}):
    sys.exit("T2 machinery broken: the sweep flagged a product-named claim (inverted)")
if not bare_claim_sweep({"f-plant.yaml": 'limits:\n  amd.com/gpu: 1\n'}):
    sys.exit("T2 machinery broken: a planted bare amd.com/gpu claim escaped the sweep (teeth dead — the blast-radius guard is silence)")
hits = bare_claim_sweep(manifests)
if hits:
    sys.exit("T2: LIVE bare amd.com/gpu claim line(s) exist — the prune-safe blast-radius law is broken and C05's note now mis-states reality:\n" + "\n".join(hits[:10]))

# --- the note carries the grounded identities ---
errs = []
for name in ("amd-gpu-device-plugin-daemonset", "gpu-amd-gpu-device-plugin-daemonset"):
    if name not in note:
        errs.append(f"the note never names the DaemonSet {name} (EXPLORE §4 records both; the prune targets the first)")
for claim in ('amd.com/gpu-r9700: "2"', 'amd.com/gpu-w7900: "1"'):
    if claim not in note:
        errs.append(f"the note does not cite the claim string {claim!r} from the on-disk values (cite-by-string law)")
for tok in ("1.31.0.9", "1.31.0.12"):
    if tok not in note:
        errs.append(f"the note never names image tag {tok} (the two live DS images anchor the identity receipts)")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T2: the live repo-clean/coherence claim is violated (C05 AC3 — diagnostics above)"
  ok "T2: re-verified LIVE — zero rocm/k8s-device-plugin hits in services/, charts.amd-gpu versionless/internal, zero bare amd.com/gpu claim lines repo-wide (planted fixture proves the sweep sees them), and the note names both DS identities, both image tags and both claim strings by string"
fi

# ---------------------------------------------------------------------------
# T3: the post-prune capacity law (C05 §EXPECTED-CAPACITY).
# ---------------------------------------------------------------------------
if want t3; then
  [ -f "$NOTE" ] || fail "T3: $NOTE missing (designed-RED until dev lands the note)"
  rc=0
  python3 - "$NOTE" <<'PY' || rc=$?
import re, sys

doc = open(sys.argv[1]).read()
lines = doc.splitlines()

def section(tok):
    start = None
    for i, ln in enumerate(lines):
        if re.match(r"^#{1,6}\s", ln) and tok in ln:
            start = i
            break
    if start is None:
        return ""
    j = start + 1
    while j < len(lines) and not re.match(r"^#{1,6}\s", lines[j]):
        j += 1
    return "\n".join(lines[start:j])

def capacity_law(sec, label):
    errs = []
    if not re.search(r"(?i)gpu-r9700[^\n]{0,10}\b2\b|amd\.com/gpu-r9700:\s*2", sec):
        errs.append(f"{label}: no gpu-r9700 count-2 expectation")
    if not re.search(r"(?i)(one|single|1) plugin|ONE plugin", sec):
        errs.append(f"{label}: does not pin that ONE plugin does the advertising after the prune")
    has_absent = re.search(r"(?i)absent|not (present|advertised)|gone|disappear", sec)
    has_zero = re.search(r"(?i)present[^\n]{0,40}(at[ \t]*)?0|at[ \t]+count[ \t]+0|COUNT 0|0 \(zero\)|retention", sec)
    if not (has_absent and has_zero):
        errs.append(f"{label}: must name BOTH passing bare-amd.com/gpu shapes — absent AND present-at-count-0 (cf-144 kubelet-retention precedent; demanding instant key disappearance is the fiction this section forbids)")
    return errs

# Teeth: a law naming only the absent shape reddens.
good = "bare amd.com/gpu ends ABSENT or present at COUNT 0 (kubelet retention, cf-144); amd.com/gpu-r9700: 2 from one plugin"
if capacity_law(good, "f-good"):
    sys.exit("T3 machinery broken: the CONFORMING capacity-law fixture failed (always-red)")
if not capacity_law("bare amd.com/gpu must disappear immediately; amd.com/gpu-r9700: 2 from one plugin", "f-instant"):
    sys.exit("T3 machinery broken: an instant-disappearance-only law passed — the retention-precedent guard is inert (teeth dead)")

errs = capacity_law(section("EXPECTED-CAPACITY"), "§EXPECTED-CAPACITY")
if not re.search(r"(?i)cf-144|retention", section("EXPECTED-CAPACITY")):
    errs.append("§EXPECTED-CAPACITY does not name the cf-144 kubelet-retention precedent behind the both-shapes law")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T3: the capacity-expectation law is violated (C05 AC/T3 — diagnostics above)"
  ok "T3: §EXPECTED-CAPACITY pins gpu-r9700: 2 from ONE plugin and accepts BOTH bare-key shapes (absent / present-at-0, cf-144 retention precedent) — the instant-disappearance fiction reddens the same path"
fi

# ---------------------------------------------------------------------------
# T4: read-only / owner-executed law — the same verb scan C03's T4 runs.
# ---------------------------------------------------------------------------
if want t4; then
  [ -f "$NOTE" ] || fail "T4: $NOTE missing (designed-RED until dev lands the note)"
  rc=0
  python3 - "$NOTE" <<'PY' || rc=$?
import re, sys

lines = open(sys.argv[1]).read().splitlines()
OWNER = re.compile(r"(?i)owner[- ](?:executed|run|lane)|human[- ]owned")
CLUSTER_MUT = re.compile(r"kubectl[ \t]+(apply|create|delete|scale|edit|patch|label|annotate|cordon|drain|taint|run|rollout)|helm[ \t]+(install|upgrade|uninstall|rollback)|argocd[ \t]+(app[ \t]+)?(sync|delete)")
EXEC = re.compile(r"kubectl[ \t]+exec")
HOST_WRITE = re.compile(r"systemctl[ \t]+(edit|restart|start|stop|enable|disable|daemon-reload|set-property)|echo[^\n>]*>[^\n]*/(sys|proc|etc)/|tee[^\n]*/(sys|proc|etc)/|sysctl[ \t]+-w|modprobe[ \t]|grubby|setpci|apt-get[ \t]+install|(rm|mv|cp|touch)[^\n|]*[ \t]/etc/")

def scan(lines, label):
    errs = []
    for i, ln in enumerate(lines):
        prev = lines[i - 1] if i else ""
        if re.match(r"^\s*#", ln):  # comment naming the law it states is exempt
            continue
        marked = any(OWNER.search(x) for x in (ln, prev))
        if EXEC.search(ln):
            errs.append(f"{label}:{i+1}: kubectl EXEC barred outright (no pod-exec tier)")
        if CLUSTER_MUT.search(ln) and not marked:
            errs.append(f"{label}:{i+1}: unmarked cluster mutation — legal ONLY owner-executed-marked (the one delete-daemonset line must carry the marker): {ln.strip()[:90]}")
        if HOST_WRITE.search(ln) and not marked:
            errs.append(f"{label}:{i+1}: unmarked host write: {ln.strip()[:90]}")
    return errs

if not scan(["systemctl restart alloy"], "f-unmarked"):
    sys.exit("T4 machinery broken: an unmarked host write passed (always-green scan)")
if scan(["OWNER-EXECUTED: kubectl -n default delete daemonset amd-gpu-device-plugin-daemonset"], "f-marked"):
    sys.exit("T4 machinery broken: the marked delete-daemonset line reddened (scan inverted — the §PRUNE-OWNER-LEG route would be illegal)")
if not scan(["kubectl exec -it x -- sh"], "f-exec"):
    sys.exit("T4 machinery broken: kubectl exec passed the outright ban (teeth dead)")

errs = scan(lines, "note")
if errs:
    print("\n".join(errs[:8]), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T4: the read-only/owner-executed law is violated (C05 AC4 — diagnostics above)"
  ok "T4: zero unmarked mutations (the delete route exists only owner-executed-marked), kubectl exec absent outright — the same verb law C03's suite enforces"
fi

# ---------------------------------------------------------------------------
# T5: the W7900 characterization (cf-161's pre-rule quoted faithfully, the
#     lspci closure receipt OPEN, no re-ruling).
# ---------------------------------------------------------------------------
if want t5; then
  [ -f "$NOTE" ] || fail "T5: $NOTE missing (designed-RED until dev lands the note)"
  rc=0
  python3 - "$NOTE" <<'PY' || rc=$?
import re, sys

doc = open(sys.argv[1]).read()
lines = doc.splitlines()
start = None
for i, ln in enumerate(lines):
    if re.match(r"^#{1,6}\s", ln) and "W7900-CHARACTERIZATION" in ln:
        start = i
        break
if start is None:
    sys.exit("T5: no W7900-CHARACTERIZATION heading (T1 owns the token check; this arm needs the section body)")
j = start + 1
while j < len(lines) and not re.match(r"^#{1,6}\s", lines[j]):
    j += 1
sec = "\n".join(lines[start:j])

errs = []
if "ASSUMED without a pre-landed lspci paste" not in sec:
    errs.append("cf-161 C04's pre-rule is not quoted with its exact 'ASSUMED without a pre-landed lspci paste' fragment (the faithful-quote AC5 bar)")
if "never guessed" not in sec:
    errs.append("the pre-rule's 'never guessed' close is not quoted")
if "charts/radiance/values.yaml" not in sec:
    errs.append("charts/radiance/values.yaml is not named as the authority for the row/pre-rule")
if not re.search(r"lspci[^\n]*-d[ \t]*1002", sec):
    errs.append("the paste-ready closure receipt lspci -nn -d 1002: is missing")
if sec.count("1002:7551") < 1 or not re.search(r"two|2 (records|cards)", sec):
    errs.append("the receipt expectation (two [1002:7551] R9700 records) is not stated")
if "1002:7448" not in sec or not re.search(r"(?i)would|if[^\n]{0,60}(third|7448)|third[^\n]{0,60}(device|7448)", sec):
    errs.append("the third-device [1002:7448] branch is not posed CONDITIONALLY (its presence would make the plugin's enumeration the suspect — the note must not pre-decide it)")
if not re.search(r"(?i)open|pending|receipt|owner", sec):
    errs.append("the lspci closure receipt is not marked OPEN/owner-pending (C05 records the branch the receipt picks; the re-rule stays the owner's cf-161 follow-up)")
if re.search(r"(?i)(there is no|no)[^\n]{0,50}7448[^\n]{0,30}(exists|present)|7448[^\n]{0,30}(absent|definitely not)", sec):
    errs.append("the section ASSERTS the third device is absent — that is the pre-decision this chunk must not make (cf-161 owns the re-rule)")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T5: the W7900 characterization contract is violated (C05 AC5 — diagnostics above)"
  ok "T5: §W7900-CHARACTERIZATION quotes cf-161's pre-rule faithfully, names charts/radiance/values.yaml as authority, poses lspci -nn -d 1002: with the two [1002:7551] expectations, and leaves the [1002:7448] branch open for the owner receipt (no re-ruling)"
fi

printf 'PASS: gpu device-plugin capacity-note contract checks (%d ok)\n' "$checks"
