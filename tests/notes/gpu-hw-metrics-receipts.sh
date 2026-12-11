#!/usr/bin/env bash
# feat-gpu-hw-exporters C03 — receipts/triage note contract
# (chunks/C03.md "Tests", AC2-AC5, DECISIONS D10/D12; the
# tests/notes/radiance-host-tuning.sh shape with its three-state
# fixture-probe discipline).
#
# The doc under contract: .agents/notes/2026-12-05-gpu-hw-metrics-receipts.md
# (NEW in C03, designed-RED here until dev lands it). It is the at-machine
# artifact: host RAPL receipts (root/0400 law), gpu hwmon/DRM receipts (incl.
# the by-design rapl-collector-fail note, D10), PromQL verification (the
# host-scoped package-power query), the Ask B BMC triage, the DME pre-flight
# WITH its post-deploy leg (the C04 add), the deferred-cruft pointer to
# C05's capacity note, and the §LAW posture block.
#
# T1 structure/provenance/posture + D-cite resolver (fixture-probed).
# T2 pinned verbatim strings (receipt commands, metric names, honest limits,
#    the post-deploy + C05-pointer section facts).
# T3 cross-file coherence (the anti-fiction arm): hwmon/drm names the note
#    queries are admitted by the SHIPPED gpu allowlist; every node_rapl
#    mention sits in host context; node_rapl never pairs with k8s_cluster_name.
# T4 read-only / owner-executed law + no-secrets bar.
# T5 no-GitOps-meaning bar (apply/helm-install/argocd-sync/exec banned
#    outright; sync-order prose owner-framed).
# T6 quality-gate posture: npx aislop ci --changes when runnable offline.
#
# Run from the repo root:
#   bash tests/notes/gpu-hw-metrics-receipts.sh        # T1..T6
#   bash tests/notes/gpu-hw-metrics-receipts.sh T2     # subset
#   HW_RECEIPTS_NOTE=/tmp/probe.md bash tests/notes/gpu-hw-metrics-receipts.sh T1
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

NOTE="${HW_RECEIPTS_NOTE:-.agents/notes/2026-12-05-gpu-hw-metrics-receipts.md}"
PLAN=".agents/plans/2026/2026-12-feat-gpu-hw-exporters"
DECISIONS="$PLAN/DECISIONS.md"
GPU_VALS="services/gpu/prod/values.yaml"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4 5 6; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown test id '$a' (expected T1..T6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$DECISIONS" ] || fail "prerequisite: $DECISIONS missing — the provenance resolver reads the ticket decision ledger"

# ---------------------------------------------------------------------------
# T1: seven section headings, posture+provenance up top, D-cites resolve.
# ---------------------------------------------------------------------------
if want t1; then
  [ -f "$NOTE" ] || fail "T1: $NOTE missing — C03 (the receipts/triage note) is not implemented (designed-RED until dev lands it)"
  rc=0
  python3 - "$NOTE" "$DECISIONS" <<'PY' || rc=$?
import re, sys

doc = open(sys.argv[1]).read()
decisions = open(sys.argv[2]).read()

SECTIONS = ["RECEIPT-HOST-RAPL", "RECEIPT-GPU-HWMON", "VERIFY-PROMQL",
            "BMC-TRIAGE", "DME-PREFLIGHT", "DEFERRED-CRUISE", "LAW"]

def heading_lines(text):
    return [ln for ln in text.splitlines() if re.match(r"^#{1,6}\s", ln)]

def declared_dnotes(dec_text):
    return {int(m.group(1)) for m in re.finditer(r"(?m)^\s*-?\s*\*\*D(\d+)\b", dec_text)}

def resolve_dnotes(text, dset):
    """Bare D-notes resolve against the ticket DECISIONS.md; citations
    preceded by a cf- id on the same line are cross-ticket references and
    exempt (they resolve in their own ticket's ledger)."""
    errs = []
    for m in re.finditer(r"(?<![0-9A-Za-z.\-])D(\d+)\b", text):
        line = text[text.rfind("\n", 0, m.start()) + 1: m.start()]
        if re.search(r"cf-\d+", line):
            continue
        n = int(m.group(1))
        if n not in dset:
            errs.append(f"D{n}: no D{n} entry in the ticket DECISIONS.md (stale or fabricated pointer)")
    return errs

# Three-state probe of the machinery (the radiance-host-tuning T1 law):
# conforming cites GREEN, a fabricated D-number REDS the same code path.
dset = declared_dnotes(decisions)
if not dset:
    sys.exit("resolver machinery broken: no D-notes parsed from DECISIONS.md")
if resolve_dnotes("Grounded in D7, D8 and the D10/D11 rulings; cf-143 D26 stays elsewhere.", dset):
    sys.exit("resolver machinery broken: a CONFORMING cite fixture failed (always-red)")
if not resolve_dnotes("Per D200 this holds.", dset):
    sys.exit("resolver machinery broken: a fabricated D200 resolved (teeth dead — vacuous resolver)")
sec_probe = ["## §RECEIPT-HOST-RAPL — x", "## §LAW — y"]
if not all(any(tok in h for h in sec_probe) for tok in ("RECEIPT-HOST-RAPL", "LAW")):
    sys.exit("resolver machinery broken: the heading-token matcher is not matching its fixture")

heads = heading_lines(doc)
errs = []
for tok in SECTIONS:
    if not any(tok in h for h in heads):
        errs.append(f"section token {tok} has no markdown heading (the seven C03 sections are contract, not prose)")
head_window = "\n".join(doc.splitlines()[:40])
for pat, what in (
    (r"(?i)owner[- ]executed|owner-executed|owner runs|owner-execution", "the owner-executed posture line"),
    (r"(?i)read[- ]only", "the read-only law"),
    (r"(?i)argocd", "the ArgoCD-only posture"),
    (r"2026-12-feat-gpu-hw-exporters", "the ticket-folder provenance"),
    (r"(?i)EXPLORE", "the EXPLORE provenance"),
    (r"(?i)Ask A", "the RESEARCH Ask A provenance"),
    (r"(?i)Ask B", "the RESEARCH Ask B provenance"),
):
    if not re.search(pat, head_window):
        errs.append(f"first ~40 lines miss {what} (C03 AC2: posture + provenance stated up top)")
if not re.search(r"(?<![0-9A-Za-z.\-])D\d+\b", doc):
    errs.append("the note cites no D-note — §LAW's provenance names the decisions it relies on")
errs += resolve_dnotes(doc, dset)
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T1: the note's structure/provenance/posture contract is violated (C03 AC2 — diagnostics above)"
  ok "T1: all seven section tokens exist as headings, the owner-executed/read-only/ArgoCD-only posture + ticket/EXPLORE/Ask A/Ask B provenance sit in the first 40 lines, and every D-cite resolves against the ticket DECISIONS (resolver proven live: conforming-green, fabricated-D-red)"
fi

# ---------------------------------------------------------------------------
# T2: pinned verbatim strings + section-scoped facts.
# ---------------------------------------------------------------------------
if want t2; then
  [ -f "$NOTE" ] || fail "T2: $NOTE missing (designed-RED until dev lands the note)"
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
        return None
    j = start + 1
    while j < len(lines) and not re.match(r"^#{1,6}\s", lines[j]):
        j += 1
    return "\n".join(lines[start:j])

MANDATED = [
    "ipmitool -I open mc info", "sdr elist all", "lan print 1", "/redfish/v1/",
    "energy_uj", "node_rapl_package_joules_total", "node_hwmon_chip_names",
    "node_hwmon_power_average_watt", "node_drm_gpu_busy_percent",
    "--collector.drm", 'endTime: "now"',
]
errs = [f"mandated verbatim string {s!r} absent (C03 T2 receipt strings move with the suite — same wave)"
        for s in MANDATED if s not in doc]

# D10 in the gpu receipts: the rapl collector-export failure is by design.
hw = section("RECEIPT-GPU-HWMON") or ""
if not re.search(r"node_scrape_collector_success[^\n]*\n?", hw) or \
   not re.search(r"(?is)node_scrape_collector_success[^#]{0,600}(?:rapl)[^#]{0,300}(?:expected|by design|by-design|do not alert|not alert)|(?:rapl)[^#]{0,200}(?:expected|by design|by-design)", hw):
    errs.append("§RECEIPT-GPU-HWMON does not carry the D10 note: node_scrape_collector_success{collector=\"rapl\"} 0 is EXPECTED in this VM and must never be alerted on")
# Honest limits (Ask A/Ask B): package-wide host-scoped watts; no watt sensor.
if not re.search(r"(?is)package[^\n]{0,160}(whole|host)|(whole|host)[^\n]{0,160}package", doc) \
   or not re.search(r"(?is)(never|not)[^\n]{0,120}sum", doc):
    errs.append("the package-wide/host-scoped watt limit is missing: the RAPL series is the whole physical package and must not be summed with GPU watts as node power (plan Risks, D10)")
if not re.search(r"(?i)PMBus|no watt|ATX PSU", doc):
    errs.append("Ask B's honest limit is missing: the board has no watt sensor (ATX PSU, no PMBus) — a revived BMC adds no power metering")
# Host-scoped package-power PromQL (the query shape the owner pastes).
if not re.search(r"rate\(node_rapl_package_joules_total\{[^\n]*instance=\"pve-svr\"[^\n]*job=\"integrations/unix\"", doc):
    errs.append("§VERIFY-PROMQL lacks the host-scoped package-power query rate(node_rapl_package_joules_total{instance=\"pve-svr\",job=\"integrations/unix\"}[5m])")
# C04-era DME section: the post-deploy leg exists (job name + gpu_* survival probe).
dme = section("DME-PREFLIGHT") or ""
if "default/amd-metrics-exporter" not in dme:
    errs.append("§DME-PREFLIGHT never names the shipped job default/amd-metrics-exporter (C04's shape — the post-deploy receipt is keyed on it)")
if not re.search(r"gpu_\.\*|\{__name__", dme):
    errs.append("§DME-PREFLIGHT lacks the post-deploy gpu_* survival probe (the count-by-name shape against the central TSDB)")
if not re.search(r"(?i)post[- ]deploy|after[^\n]{0,40}sync", dme):
    errs.append("§DME-PREFLIGHT does not carry the post-deploy owner-receipt leg the replan round added (ruling (a)=IN)")
if not re.search(r"(?i)power[^\n]{0,120}(absent|legitimately)", dme):
    errs.append("§DME-PREFLIGHT does not state POWER as legitimately absent on this guest (D15's expected receipt shape)")
# Deferred-cruft points at C05's note (the prune home moved there, D16/D18).
dc = section("DEFERRED-CRUISE") or ""
if "2026-12-05-gpu-device-plugin-capacity.md" not in dc:
    errs.append("§DEFERRED-CRUISE does not point at .agents/notes/2026-12-05-gpu-device-plugin-capacity.md — C05's note is the prune/W7900 home (D18 amendment)")
if "ipmi_exporter" not in dc:
    errs.append("§DEFERRED-CRUISE does not name ipmi_exporter as the sole still-deferred item (ruling (b))")
bmc = section("BMC-TRIAGE") or ""
if not re.search(r"(?i)link LED", bmc):
    errs.append("§BMC-TRIAGE misses Ask B's 'link LED proves (almost) nothing' — the twice-documented false-proof class")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T2: the note's completeness contract is violated (C03 AC/T2 — diagnostics above)"
  ok "T2: all mandated verbatim strings present; the D10 rapl-by-design note, both honest-limit statements, the host-scoped package-power query, the DME post-deploy leg (job default/amd-metrics-exporter, gpu_* probe, power-legitimately-absent) and the C05-note pointer all sit in their sections"
fi

# ---------------------------------------------------------------------------
# T3: cross-file coherence (anti-fiction): the note may not claim metric
#     shapes the shipped C01/C02 allowlists do not admit, and node_rapl
#     never reads as a k8s-path metric.
# ---------------------------------------------------------------------------
if want t3; then
  [ -f "$NOTE" ] || fail "T3: $NOTE missing (designed-RED until dev lands the note)"
  rc=0
  python3 - "$NOTE" "$GPU_VALS" <<'PY' || rc=$?
import re, sys, yaml

note = open(sys.argv[1]).read()
vals = yaml.safe_load(open(sys.argv[2]))
try:
    inc = (((vals["k8s-monitoring"]["k8s-monitoring"]
             .get("hostMetrics") or {}).get("linuxHosts") or {})
           .get("metricsTuning") or {}).get("includeMetrics") or []
except (KeyError, TypeError):
    inc = []

def coherence(note_text, stems, label):
    errs = []
    # (a) every node_hwmon_*/node_drm_* name the note queries must be
    #     admitted by a stem in the SHIPPED gpu allowlist.
    hwmon_drm_stems = [s for s in stems if s.startswith(("node_hwmon_", "node_drm_"))]
    for name in sorted(set(re.findall(r"node_(?:hwmon|drm)_[A-Za-z0-9_]+", note_text))):
        if not any(re.fullmatch(stem, name) for stem in hwmon_drm_stems):
            errs.append(f"{label}: note queries {name} but the gpu allowlist admits no matching stem (stems: {hwmon_drm_stems}) — the metric would be relabelled away before the TSDB")
    # (b) every node_rapl mention line carries host context (pve-svr or
    #     integrations/unix) — the family is host-side only (D10).
    for i, ln in enumerate(note_text.splitlines(), 1):
        if "node_rapl" in ln:
            if "pve-svr" not in ln and "integrations/unix" not in ln:
                errs.append(f"{label}:L{i}: node_rapl mention without pve-svr/integrations/unix host context: {ln.strip()[:90]!r}")
    # (c) node_rapl may never sit next to k8s_cluster_name.
    for i, ln in enumerate(note_text.splitlines(), 1):
        if "node_rapl" in ln and "k8s_cluster_name" in ln:
            errs.append(f"{label}:L{i}: node_rapl paired with k8s_cluster_name — the k8s path carries no RAPL (D10; this pairing is the fiction class this arm exists to catch)")
    return errs

if not [s for s in inc if s.startswith(("node_hwmon_", "node_drm_"))]:
    sys.exit("T3: the gpu allowlist in services/gpu/prod/values.yaml admits no node_hwmon_/node_drm_ stems — C01 has not shipped, so the note's metric claims are unfounded by construction")

# Teeth: conforming fixture green; the k8s_cluster_name pairing and a
# never-admitted metric name red — through the SAME code path.
stems = [s for s in inc if s.startswith(("node_hwmon_", "node_drm_"))]
good = 'temp rate(node_rapl_package_joules_total{instance="pve-svr",job="integrations/unix"}[5m])\nnode_hwmon_chip_names{k8s_cluster_name="gpu"}\n'
if coherence(good, stems, "f-good"):
    sys.exit("T3 machinery broken: the CONFORMING fixture failed the coherence checker (always-red)")
if not coherence('rate(node_rapl_package_joules_total{k8s_cluster_name="gpu"})\n', stems, "f-pair"):
    sys.exit("T3 machinery broken: the node_rapl + k8s_cluster_name fixture passed — the anti-fiction arm is inert")
if not coherence("node_hwmon_power_average_watt node_drm_bogus_metric_x\n", ["node_hwmon_.*", "node_drm_gpu_.*"], "f-bogus"):
    sys.exit("T3 machinery broken: an unadmitted node_drm_* name passed — the allowlist join is inert (teeth dead)")
if coherence("node_rapl_package_joules_total{instance=\"pve-svr\",job=\"integrations/unix\"}\n", stems, "f-host") :
    sys.exit("T3 machinery broken: the host-context fixture should pass but failed — the context law is inverted")

errs = coherence(note, stems, "note")
if errs:
    print("\n".join(errs[:8]), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T3: cross-file coherence violated (C03 T3 anti-fiction — diagnostics above)"
  ok "T3: every node_hwmon_*/node_drm_* name in the note is admitted by the shipped gpu allowlist, every node_rapl mention sits on a pve-svr/integrations/unix line, and the k8s_cluster_name pairing reddens the same code path that greens the host-shaped query"
fi

# ---------------------------------------------------------------------------
# T4: read-only / owner-executed law + no-secrets (the runbook T3 verb sets).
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
HOST_WRITE = re.compile(r"systemctl[ \t]+(edit|restart|start|stop|enable|disable|daemon-reload|set-property)|cpupower[ \t]+(set|frequency-set)|echo[^\n>]*>[^\n]*/(sys|proc|etc)/|tee[^\n]*/(sys|proc|etc)/|sysctl[ \t]+-w|swapoff|modprobe[ \t]|grubby|setpci|apt-get[ \t]+install|zypper[^\n|]*(install|addp)|ipmitool[^\n|]*(lan[ \t]+set|mc[ \t]+reset|chassis[ \t]+boot|raw[ \t])|(rm|mv|cp|touch)[^\n|]*[ \t]/etc/")

def scan(lines, label):
    errs = []
    for i, ln in enumerate(lines):
        prev = lines[i - 1] if i else ""
        if re.match(r"^\s*#", ln):  # a comment naming the law it states is exempt (runbook idiom)
            continue
        marked = any(OWNER.search(x) for x in (ln, prev))
        if EXEC.search(ln):
            errs.append(f"{label}:{i+1}: kubectl EXEC is barred outright (no pod-exec tier — AGENTS MCP law)")
        if CLUSTER_MUT.search(ln) and not marked:
            errs.append(f"{label}:{i+1}: unmarked cluster-mutating command — the note is ZERO GitOps; legal only owner-executed-marked: {ln.strip()[:90]}")
        if HOST_WRITE.search(ln) and not marked:
            errs.append(f"{label}:{i+1}: unmarked host WRITE — systemctl/ipmitool-writes/package installs/echo-to-/sys are owner-executed prose steps: {ln.strip()[:90]}")
    return errs

# Teeth: an unmarked systemctl restart reddens; the marked form greens.
if not scan(["systemctl restart alloy"], "f-unmarked"):
    sys.exit("T4 machinery broken: an unmarked host write passed the verb scan (always-green scan)")
if scan(["OWNER-EXECUTED: systemctl restart alloy"], "f-marked"):
    sys.exit("T4 machinery broken: the owner-executed-marked line reddened (scan inverted)")
if not scan(["kubectl exec -it x -- sh"], "f-exec"):
    sys.exit("T4 machinery broken: kubectl exec passed the outright ban (teeth dead)")

errs = scan(lines, "note")
if errs:
    print("\n".join(errs[:8]), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T4: the read-only/owner-executed law is violated (C03 AC4 — diagnostics above)"
  ok "T4: zero unmarked cluster mutations or host writes, kubectl exec absent outright (marker mechanism identical to the runbook's, proven both ways by fixtures)"
  secrets=$(grep -nE 'OVERRIDE_VIA|bitwardenIds|[0-9a-f]{26}|-----BEGIN|(password|passwd|token|secret)[[:space:]]*[:=][[:space:]]*[A-Za-z0-9<"]' "$NOTE" | grep -vE '^\s*[0-9]+:\s*#|<PASSWORD>|-P[[:space:]]+<' || true)
  [ -z "$secrets" ] \
    || fail "T4: the note carries secret-shaped content (C03 ships none — BMC passwords live on the machine, not in git): $secrets"
  ok "T4b: no secrets in the note (no Bitwarden ids, no PEM/credential assignments; placeholder-class BMC auth only)"
fi

# ---------------------------------------------------------------------------
# T5: no-GitOps-meaning bar — apply/install/sync banned outright and the
#     sync-order prose framed as owner-executed.
# ---------------------------------------------------------------------------
if want t5; then
  [ -f "$NOTE" ] || fail "T5: $NOTE missing (designed-RED until dev lands the note)"
  rc=0
  python3 - "$NOTE" <<'PY' || rc=$?
import re, sys

lines = open(sys.argv[1]).read().splitlines()
BAN = re.compile(r"kubectl[ \t]+apply|helm[ \t]+(install|upgrade)|argocd[ \t]+app[ \t]+sync")
SYNC = re.compile(r"(?i)\b(sync|syncs|synced|syncing)\b")
OWNER = re.compile(r"(?i)owner|human[- ]owned|you run|your (call|decision)")
errs = []
for i, ln in enumerate(lines):
    prev = lines[i - 1] if i else ""
    if BAN.search(ln):
        errs.append(f"{i+1}: GitOps mutation verb appears in the note (the note performs none — the sync is the owner's act described, never a runnable line): {ln.strip()[:90]}")
    elif SYNC.search(ln) and not (OWNER.search(ln) or OWNER.search(prev)):
        errs.append(f"{i+1}: a sync mention without an owner/human frame on the same or preceding line (C03 T5: the sync order is owner-executed prose): {ln.strip()[:90]}")
if errs:
    print("\n".join(errs[:8]), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T5: the no-GitOps-meaning bar is violated (C03 T5 — diagnostics above)"
  ok "T5: zero kubectl apply / helm install|upgrade / argocd app sync lines, and every sync mention is owner-framed prose (the note ships zero GitOps meaning — landing it changes nothing)"
fi

# ---------------------------------------------------------------------------
# T6: quality-gate posture — aislop ci --changes when it can run offline
#     (the plan's Commands pin aislop@0.20.0; the local cache is what the
#     npx --no-install posture can reach without network — the CI lane runs
#     the pinned version).
# ---------------------------------------------------------------------------
if want t6; then
  if ! command -v npx >/dev/null 2>&1; then
    skip "T6: npx unavailable — run 'npx --yes aislop@0.20.0 ci --changes' per plan Commands"
  elif ! npx --no-install aislop --version >/dev/null 2>&1; then
    skip "T6: aislop not cached for offline npx --no-install — run 'npx --yes aislop@0.20.0 ci --changes' (plan Commands quality leg) before hand-back"
  else
    out=$(npx --no-install aislop ci --changes 2>&1) \
      || { printf '%s\n' "$out" | tail -12; fail "T6: aislop ci --changes failed the gate (AC5 — fix the flagged files, do not lower the gate)"; }
    ok "T6: aislop ci --changes clears the gate (offline posture $(npx --no-install aislop --version 2>/dev/null); CI runs the pinned aislop@0.20.0)"
  fi
fi

printf 'PASS: gpu hw-metrics receipts-note contract checks (%d ok)\n' "$checks"
