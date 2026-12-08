#!/usr/bin/env bash
# cf-143 C06 — the radiance on-target acceptance runbook contract
# (chunks/C06.md Tests: "The T1–T5 contract above is the test list; the test
# session authors it against the step names before dev writes the doc
# (designed-red until C06 dev lands — the accepted shape)").
#
# The doc under contract: .agents/notes/radiance-on-target-acceptance.md —
# operator-run, MANDATORY pre-deploy gates (step 0 a–e incl. the naming
# receipts), the owner-executed strata scale-down/restore protocol (Q10 —
# never a GitOps change), the FULL-profile 8-session gate + refusal ladder,
# the higher-wins polarity live-check (Q2 — fails loudly if the retired vLLM
# 1/5/9 was ever ported unflipped), the image smoke leg (Q8 retire-on-failure),
# the lockstep-revert rollback law (R6-Q4-4). Step groups 0–11 (twelve —
# two more than the vllm idiom's eleven).
#
# COMMAND LAW (T1/T2), the vllm shape + the owner-execution carve the chunk
# names: repo steps are read+curl+git ONLY — no kubectl apply/create/delete/
# scale/patch/exec/rollout/argocd-sync instruction lines. The strata scale-
# down IS documented as an OWNER-EXECUTED command (the exact kubectl scale
# recorded for convenience): a mutation line is legal ONLY where marked with
# the token `OWNER-EXECUTED` on the same line or the immediately preceding
# line. That marker is the contract — the checker distinguishes the two by
# nothing else.
#
# T2 rendered-config equality (cf-161 R2 re-aim, dated; era law from C06/D43):
# the runbook carries its DRY_RUN expectation as a fenced rendered-config
# block (YAML carrying `kv-cache-dtype:`) — EXACTLY ONE such block; its leaf
# map must equal the radiance.yaml the SHIPPED FORM boots against the fn
# lane's rendered env through the radiance testlib harness (the earlier eras
# read the chart serveArgs, then the block args against the composed argv —
# replaced in place, never silently; 2.x refuses the pre-2.0 CLI, so the
# booted config is the only witness), the
# env-fed scalars (hostPoolMib/maxModelLen) checked as an equality CHAIN from
# the single source (D43/D12 2026-11-23 — no literals, a ceiling ruling cannot
# stale them; hostPoolMib chains as the MODEL TOTAL the env ships, the ledger
# stating the per-rank figure with its derivation); 8 (FORM-fixed) + tp-2
# (topology) stay constants. The
# guaranteedMemoryGi
# needle STAYS at 110 — owner ruling "Hold 110, re-pin after the print"
# (P11, 2026-11-21) makes the draft-shipped 48 a REJECTED value, so this
# script also BANS a 48 memory shape on both sides; the DOWN re-pin rides a
# post-TP2-boot owner-receipt leg and its day will re-pin these needles in
# ONE wave with the scalars (annotate-never-rewrite era law). C12 AC1's
# naive "110Gi" collision with strata's limit line keeps the needle
# scope-aware (guaranteedMemoryGi context).
#
# T4 citation resolver: the vllm T4 regex shape extended to THIS folder's
# RESEARCH.md incl. the §R6 block (forms: RQ<n>, R6-Q<n>, R6-Q4-<row>,
# §R6, OQ<m>, R6 OQ<m>), and the runbook must cite research at least once
# (numbers trace to RESEARCH or the shipped values — none to the card guide).
#
# Run from the repo root:
#   bash tests/notes/radiance-runbook.sh            # T1..T5
#   bash tests/notes/radiance-runbook.sh T1 T2      # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RUNBOOK="${RAD_RUNBOOK:-.agents/notes/radiance-on-target-acceptance.md}"
RESEARCH="${RAD_RESEARCH:-.agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/RESEARCH.md}"
VALS="${RAD_VALS:-services/gpu/prod/values.yaml}"   # cf-160 C02: the fn lane's home
RAD_CHART="${RAD_CHART_VALUES:-charts/radiance/values.yaml}"
AMD_CHART="${RAD_AMD_CHART_VALUES:-charts/amd-gpu/values.yaml}"
CATALOG=".opencode/opencode.jsonc"

# ---------------------------------------------------------------------------
# GPU RESOURCE-NAME CONSTANTS — C08 D24 lane ruling landed (marked single edit
# site, bash twin of charts/amd-gpu/tests/amd_gpu_testlib.py's block; any
# future lane move edits here + that block, never needle archaeology). T3's
# name needles read these; the patched-table/watch sentences are pinned there
# too (T-E docs sweep).
R9700_CLAIM="amd.com/gpu-r9700"    # D21 (2026-11-22): ids-table product `r9700`
RETIRED_R9700_CLAIM="amd.com/gpu-r9700"-"1"   # split: the needle must not be its own hit
APU_CLAIM="amd.com/gpu-8060s"
# cf-161 C02 re-anchor, dated: the digest pair is the Q1 pin trio's, read from
# the testlib's registry-grounded constants (no forked literals — the retired
# 1.17.0-era 6fb0e99b/c2acbaa3 pair must name no ledger anymore). A single
# import resolves both for every leg that needs them.
DIGEST_ENV="$(python3 -c 'import sys; sys.path.insert(0, "charts/radiance/tests"); import radiance_testlib as R; print(f"{R.AMD64_IMAGE_MANIFEST} {R.INDEX_DIGEST}")' 2>/dev/null || true)"
DIGEST_MANIFEST="${DIGEST_ENV%% *}"
DIGEST_INDEX="${DIGEST_ENV##* }"

checks=0

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()  { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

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

# --- T1: existence, twelve step groups (0-11) in order, posture line, command law
if want t1; then
  if [ ! -f "$RUNBOOK" ]; then
    fail "T1: $RUNBOOK missing — C06 (the on-target acceptance runbook) is not implemented"
  fi
  lines=$(wc -l < "$RUNBOOK")
  if [ "$lines" -lt 250 ]; then
    fail "T1: the runbook is only $lines lines — twelve step groups with the five (a)-(e) gates, the receipts and the ladder cannot fit (want >= 250)"
  fi
  if ! python3 - "$RUNBOOK" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
first = {}
for i, ln in enumerate(text.splitlines()):
    if not ln.startswith("#"):
        continue
    for n in range(12):
        if n in first:
            continue
        if re.match(rf"^#{{1,6}}\s*(Step\s+)?{n}(?=[.: \t—–-]|$)", ln):
            first[n] = i
missing = [n for n in range(12) if n not in first]
if missing:
    sys.exit(f"missing step-group headers for steps: {missing}")
seq = [first[n] for n in sorted(first)]
if seq != sorted(seq):
    sys.exit(f"step-group headers out of order: {first}")
PY
  then
    fail "T1: the runbook does not carry all twelve step-group headers (0-11) in order (C06 Tasks step list)"
  fi
  # AC3 posture: the opening states operator-run, mandatory pre-deploy gates,
  # the owner-executed scale-down protocol, and no repo-side cluster mutation.
  if ! python3 - "$RUNBOOK" <<'PY'
import re, sys
head = "\n".join(open(sys.argv[1]).read().splitlines()[:40]).lower()
errs = []
for pat, what in (
    (r"operator", "operator-run posture"),
    (r"mandatory", "MANDATORY pre-deploy gates"),
    (r"(owner[- ]executed|owner runs|scale.?down protocol)", "the owner-executed scale-down protocol"),
    (r"(no|never|not)[^.\n]{0,60}(gitops|repo[- ]side|cluster mutation)", "the no-repo-side-mutation statement"),
):
    if not re.search(pat, head):
        errs.append(what)
if errs:
    sys.exit("posture line(s) missing from the first 40 lines: " + "; ".join(errs))
PY
  then
    fail "T1: AC3's first-line posture (operator-run, mandatory gates, owner scale-down, no repo mutation) is not stated up top"
  fi
  # Command law, vllm shape + the OWNER-EXECUTED carve (header contract):
  # repo lines may not instruct kubectl mutations or argocd syncs; kubectl
  # exec is barred outright (no pod-exec tier, AGENTS MCP law); mutation
  # verbs are tolerated ONLY owner-marked (same or previous line).
  if ! python3 - "$RUNBOOK" <<'PY'
import re, sys
lines = open(sys.argv[1]).read().splitlines()
MUT = re.compile(r"kubectl[ \t]+(apply|create|delete|scale|edit|patch|label|annotate|cordon|drain|taint|run|rollout)")
EX = re.compile(r"kubectl[ \t]+exec")
SYNC = re.compile(r"argocd[ \t]+app[ \t]+sync")
OWNER = re.compile(r"OWNER-EXECUTED")
errs = []
for i, ln in enumerate(lines):
    if re.match(r"^\s*#", ln):          # comment lines may NAME the law they state (vllm exemption)
        continue
    if EX.search(ln) and not any(OWNER.search(x) for x in (ln, lines[i - 1] if i else "")):
        errs.append(f"{i+1}: a kubectl EXEC instruction — pod-exec is not a sanctioned runbook shape even owner-side: {ln.strip()[:90]}")
    if SYNC.search(ln) and not any(OWNER.search(x) for x in (ln, lines[i - 1] if i else "")):
        errs.append(f"{i+1}: an argocd app sync instruction — sync is ArgoCD's own reconciliation: {ln.strip()[:90]}")
    if MUT.search(ln) and not any(OWNER.search(x) for x in (ln, lines[i - 1] if i else "")):
        errs.append(f"{i+1}: unmarked cluster-mutating command (needs the OWNER-EXECUTED marker on this or the previous line): {ln.strip()[:90]}")
if errs:
    print("\n".join(errs[:8]), file=sys.stderr); sys.exit(1)
PY
  then
    fail "T1: the read+curl+git command law is violated (unmarked mutation / argocd sync / kubectl exec) — the strata scale-down must appear as OWNER-EXECUTED-marked prose with the exact kubectl scale recorded for convenience (Q10: never GitOps-ized)"
  fi
  ok "T1: the runbook exists ($lines lines), carries the twelve step-group headers (0-11) in order, states the AC3 posture up top, and obeys the read+curl+git command law with the OWNER-EXECUTED carve for the documented scale-down"
fi

# --- T2: shipped-flag equality + both-side scalars + gate order ------------------
if want t2; then
  for f in "$RUNBOOK" "$RAD_CHART"; do
    [ -f "$f" ] || fail "T2: $f missing — flag equality needs the C02 chart (and C06's runbook) on this commit"
  done
  rc=0
  python3 - "$RUNBOOK" "$RAD_CHART" "$VALS" <<'PY' || rc=$?
import re, sys, yaml
runbook, chart, vals_path = sys.argv[1:4]
rb = open(runbook).read()
# D43 (2026-11-22) carrier re-aim, era law intact; cf-161 R2 third re-aim,
# dated: the equality source moved once more — the roster block's args array
# retired, then the composed argv retired with the transport (2.x refuses the
# pre-2.0 CLI), and the witness is now the radiance.yaml the shipped FORM
# BOOTS when the sandbox runs it against the fn lane's rendered env. Same
# single source, read where the engine actually gets it: the testlib harness
# renders, extracts env, runs the carrier in a sandbox POSIX shell, and the
# dumped config is walked by config_walk (flag_pairs retired with the argv).
sys.path.insert(0, "charts/radiance/tests")
import radiance_testlib as R
ok, reason = R.helm_ready()
assert ok, f"T2 needs the render toolchain: {reason}"

comp = R.lane_composition("radiance")
facts = comp["facts"]
env = comp["env"]  # the single source: the fn lane's rendered env (D43 sizing channel)
assert facts["rc"] == 0 and facts["config"], (
    f"the serve FORM did not boot a config on the fn env (rc {facts['rc']}, stderr {facts['stderr'][:160]!r})"
)
cfg = yaml.safe_load(facts["config"])
assert isinstance(cfg, dict) and cfg, (
    f"the booted radiance.yaml is not a mapping: {facts['config'][:160]!r}"
)
leaves, models_keys = R.config_walk(cfg)
bad_dupes = sorted(leaf for leaf, hits in leaves.items() if len(hits) != 1)
assert not bad_dupes, f"rendered config repeats leaves {bad_dupes} — the set-equality law needs one witness per key"
render_flags = {leaf: str(leaves[leaf][0][1]) for leaf in leaves}

def config_diff(a, b):
    """One equality formulation for BOTH sides and the planted teeth: keys only
    in a (with values), keys only in b."""
    only_a = {k: v for k, v in a.items() if k not in b or b[k] != v}
    only_b = {k: v for k, v in b.items() if k not in a}
    return only_a, only_b

# The runbook's DRY_RUN expectation: the fenced RENDERED-CONFIG block — YAML
# carrying a kv-cache-dtype: line. The argv-era needle (--served-model-name
# <id>) retired with the transport: on 2.x the served id is the models: entry
# KEY, not a flag token (R6).
blocks = re.findall(r"```[^\n]*\n(.*?)```", rb, re.S)
shipped = [b for b in blocks if re.search(r"(?m)^\s*kv-cache-dtype\s*:", b)]
errs = []
if len(shipped) != 1:
    errs.append(
        f"expected EXACTLY ONE rendered-config expectation block (fenced YAML carrying "
        f"'kv-cache-dtype:'), found {len(shipped)} — the step-5 DRY_RUN witness must be the "
        "booted radiance.yaml; designed-red naming C02-dev's runbook re-freeze (the block "
        "still ships the 1.x-era args shape, and the equality law never passes on retired "
        "bytes like the refused dtype/pack it carries)"
    )
else:
    try:
        block_cfg = yaml.safe_load(shipped[0])
    except yaml.YAMLError as e:
        block_cfg = None
        errs.append(f"the runbook's rendered-config expectation block does not parse: {e}")
    if isinstance(block_cfg, dict):
        b_leaves, b_models = R.config_walk(block_cfg)
        bad = sorted(leaf for leaf, hits in b_leaves.items() if len(hits) != 1)
        if bad:
            errs.append(f"runbook expectation block repeats keys {bad} — one witness per key")
        b_flat = {leaf: str(b_leaves[leaf][0][1]) for leaf in b_leaves if len(b_leaves[leaf]) == 1}
        only_rb, only_render = config_diff(b_flat, render_flags)
        if only_rb or only_render:
            errs.append(f"runbook expectation block != booted config: runbook-side diff {only_rb}, "
                        f"rendered-only {only_render}")
        if b_models != models_keys:
            errs.append(f"runbook expectation block serves models keys {b_models}, want the booted "
                        f"config's {models_keys} (R6: the served id is the entry key)")
    elif block_cfg is not None:
        errs.append("the runbook's expectation block parses but is not a mapping")
# Teeth (D49): the diff formulation cannot be a tautology — a planted stale
# dtype (the startup-REFUSED fp8) must show up as a runbook-side diff, and
# an identical pair must report clean both ways.
o_rb, o_re = config_diff({"kv-cache-dtype": "fp8"}, {"kv-cache-dtype": "i8"})
assert o_rb == {"kv-cache-dtype": "fp8"} and not o_re, \
    "planted-drift: the config diff failed to refuse a stale dtype — the equality arm cannot bite"
assert config_diff({"tp": "2"}, {"tp": "2"}) == ({}, {}), \
    "planted-drift: the config diff reddens an identical pair — the equality arm is inverted"

# Scalars BOTH sides, as an EQUALITY CHAIN (re-pin 2026-11-23,
# bug-radiance-27b-context-window D12 — the constant shape retired; cf-161 R2
# third re-aim, dated): the two env-fed scalars (hostPoolMib, maxModelLen)
# flow from ONE source — the fn lane's rendered env, D43's sizing channel —
# through the shipped FORM into the booted radiance.yaml; the runbook ledger
# must name that same value. NO literals here: a ceiling/sizing ruling moves
# the source and this arm follows (the chart suite pins the expected VALUE —
# the testlib constants re-pinned at C01; this arm pins the CHAIN'S
# INTEGRITY). hostPoolMib enters the env as the MODEL TOTAL (2.4.1 reads the
# total; the roster ledger states it per rank and the step-5 prose documents
# the per-rank→total derivation — both figures are the same ruling.
# [2026-12-07 cf-161 D39-A, dated: the pin stands at 2.6.0 now — the model-total
# reading is grounded on the 2.4.1 bytes and the chain legs above derive from
# the live render, so no constant carries the version; the boot print re-verifies
# it on the new trio (U-43's adjudication family)]). The 8 is
# FORM-fixed (the FORM's own shipping byte, not env-fed) and the tp 2 is the
# topology flip — both stable, so they stay constants. The guaranteedMemoryGi
# arm stays on the BLOCK scalar (110 HELD, P11 print-gated): memory is pod
# resources, not engine config, and the block is still its one home.
cv = yaml.safe_load(open(vals_path))
block = ((cv.get("radiance") or {}).get("app-template") or {})
assert block, "services radiance roster block missing in values (C04/C03 not landed?)"
ENV_SCALARS = {
    "RADIANCE_HOST_POOL_MIB": ("host-pool-mib", "hostPoolMib (model-total pool)"),
    "RADIANCE_MAX_MODEL_LEN": ("max-model-len", "maxModelLen"),
}
def scalar_chain(envname, leaf, what, envmap, leafmap, rbtext):
    out = []
    src = envmap.get(envname)
    if src is None:
        out.append(f"{what}: the fn lane env carries no {envname} — the single source is "
                   "absent (D43: env is the lane's sizing channel)")
        return out
    src = str(src)
    if src not in rbtext:
        out.append(f"the runbook never names {src} ({what} — the single-source value the env ships)")
    got = leafmap.get(leaf)
    if got != src:
        out.append(f"the booted config {leaf} is {got!r}, want the env's {src!r} — {what} "
                   "single-source value reached the engine wrong (cf-161: env -> FORM -> radiance.yaml)")
    return out
for _envname, (_leaf, _what) in ENV_SCALARS.items():
    errs.extend(scalar_chain(_envname, _leaf, _what, env, render_flags, rb))
# Planted-drift teeth (D49): a gate that cannot fail is worse than one that
# fails. Exercise the SAME check against synthetic disagreeing inputs and
# assert it reports the drift — proving the arm is not a tautology.
assert any("reached the engine wrong" in e for e in scalar_chain(
    "RADIANCE_MAX_MODEL_LEN", "max-model-len", "maxModelLen",
    {"RADIANCE_MAX_MODEL_LEN": "999999"}, {"max-model-len": "262144"}, "999999")), \
    "planted-drift: the scalar chain check failed to detect an env/config disagreement (D49 tautology)"
assert any("never names 888888" in e for e in scalar_chain(
    "RADIANCE_MAX_MODEL_LEN", "max-model-len", "maxModelLen",
    {"RADIANCE_MAX_MODEL_LEN": "888888"}, {"max-model-len": "888888"}, "the runbook ledger text here")), \
    "planted-drift: the scalar chain check failed to detect a runbook that does not record the single source (D49 tautology)"
if not re.search(r"max-num-seqs[ \t\"':=-]*8\b|maxNumSeqs[ \t\"':=-]*8\b|8[ \t-]*sessions|8[ -]session\b|8 concurrent", rb):
    errs.append("the runbook never states the 8-session scalar")
if render_flags.get("tp") != "2":
    errs.append(f"booted config tp is {render_flags.get('tp')!r}, want '2' — the TP2 flip "
                "(doc §7/P04) never reached the engine (cf-161: env -> FORM -> radiance.yaml)")
if not re.search(r"(?<![A-Za-z-])tp[ \t\"':=-]+2\b", rb):
    errs.append("the runbook never states tp 2 (BOTH-sides pin, cf-144 C01; YAML spelling tp: 2 "
                "satisfies — the flag-token spelling retired with the transport)")
# C12 AC4 (amendment) re-pin + cf-144 P11 HOLD: the shipped scalar needle
# STAYS 110 — the 64-era reading died at the live OOM (the engine printed
# 71.04 GiB pinned against a 64.00 cgroup; the owner ruled 110 over D28's 96,
# D29) and the TP2 wave does NOT move it ("Hold 110, re-pin after the print",
# owner ruling 2026-11-21, DECISIONS P11 — the draft-shipped 48 is
# REJECTED): the DOWN re-pin to the printed class is a POST-TP2-BOOT
# OWNER-RECEIPT leg, so no 48/40 memory shape may enter either carrier until
# that print exists. SCOPE-AWARE by necessity: unlike 96, "110Gi" ALONE is
# ambiguous — strata's OWN limit reads "110Gi" (doc :117/:195 and
# charts/llama-swap/values.yaml:1319-1325) — so the needle requires the
# guaranteedMemoryGi context, line-local. A bare mention of 110 anywhere
# cannot satisfy it; a rewrite that states the scalar as "Guaranteed pair
# 110" inside the scalars line does.
if not re.search(r"guaranteedMemoryGi[^\n]{0,20}\b110\b", rb):
    errs.append("the runbook never states the 110 guaranteedMemoryGi scalar (guaranteedMemoryGi-context "
                "needle — '110Gi' alone would collide with strata's limit line, C12 AC1 amendment; "
                "cf-144 P11 keeps it 110, NOT the rejected draft 48)")
if block.get("guaranteedMemoryGi") != 110:
    errs.append(f"roster block guaranteedMemoryGi is {block.get('guaranteedMemoryGi')!r}, want 110 HELD (P11 — "
                "the DOWN re-pin awaits the first-boot print; no 48 ships this wave)")
if re.search(r"guaranteedMemoryGi[^\n]{0,20}\b(48|40)\b", rb):
    errs.append("the runbook carries a 48/40 guaranteedMemoryGi shape — the draft-shipped 48 is "
                "REJECTED (P11); the memory era flips only by the post-TP2-boot owner-receipt leg")

# Gate order: step-0 gates precede any boot text; scale-down precedes start.
m0 = re.search(r"(?m)^#{1,6}\s*(Step\s+)?0(?=[.: \t—–-]|$)", rb)
first_boot = re.search(r"(?i)\b(port-forward|application startup|first boot|engine boots)\b", rb)
if m0 and first_boot and first_boot.start() < m0.end():
    errs.append("boot text appears BEFORE the step-0 gates header (gate-order law)")
m3 = re.search(r"(?m)^#{1,6}\s*(Step\s+)?3(?=[.: \t—–-]|$).*?(?=^#{1,6}\s*(Step\s+)?4(?=[.: \t—–-]|$))", rb, re.S | re.M)
if not m3:
    errs.append("no step-3 section found for the scale-down-before-start ordering")
else:
    sec = m3.group(0)
    scale = re.search(r"kubectl[^\n]*scale[^\n]*", sec)
    start = re.search(r"(?i)(deploy|start|bring up|boot|schedul)[^\n]{0,60}radiance|radiance[^\n]{0,60}(deploy|start|bring up|boot|schedul)", sec)
    if not scale:
        errs.append("step 3 does not record the owner's kubectl scale-down command (Q10 protocol)")
    if scale and start and start.start() < scale.start():
        errs.append("step 3 mentions starting radiance BEFORE the strata scale-down — the order is the designed handshake")

if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  if [ "$rc" -ne 0 ]; then
    fail "T2: rendered-config equality / scalar pins / gate order violated (C06 T2 — diagnostics above)"
  fi
  ok "T2: the runbook's rendered-config expectation block equals the BOOTED radiance.yaml (the shipped FORM on the fn lane env, single DRY_RUN block, served id as the models: entry key), the env-fed scalars (hostPoolMib/maxModelLen) chain from the single source (rendered env -> FORM -> booted config -> runbook ledger, no literals — a ceiling ruling cannot stale them; planted-drift self-check proves the arm can fail, D49) with 8 FORM-fixed and tp-2 the topology flip, guaranteedMemoryGi HELD at 110 (P11: no 48 shape accepted), and the gate order holds (step-0 before boot text; scale-down before radiance start)"
fi

# --- T3: names block + triple-digest ledger + polarity + gates a-e ---------------
if want t3; then
  for f in "$RUNBOOK" "$VALS" "$RAD_CHART" "$AMD_CHART" "$CATALOG"; do
    [ -f "$f" ] || fail "T3: $f missing — the cross-reference needs the C02/C05/C07 artifacts (this suite's bar is the final chunk)"
  done
  rc=0
  RAD_R9700="$R9700_CLAIM" RAD_APU="$APU_CLAIM" \
  RAD_MANIFEST="$DIGEST_MANIFEST" RAD_INDEX="$DIGEST_INDEX" \
  python3 - "$RUNBOOK" "$RAD_CHART" "$AMD_CHART" "$CATALOG" <<'PY' || rc=$?
import os, re, sys
runbook, rad_chart, amd_chart, catalog = sys.argv[1:5]
r9700_claim = os.environ["RAD_R9700"]   # constants-injected (C08 D24): no forked literals
apu_claim = os.environ["RAD_APU"]
rad_manifest = os.environ["RAD_MANIFEST"]
rad_index = os.environ["RAD_INDEX"]
assert len(rad_manifest) == 71 and len(rad_index) == 71, (
    "digest needles did not resolve from the testlib constants — an empty needle would "
    "pass every `in` check vacuously (fail loud, never silently green)"
)
rb = open(runbook).read()
rc_text = open(rad_chart).read()
ac_text = open(amd_chart).read()
cat_text = open(catalog).read()
errs = []

# Names block (step 1): served id, peer URL, both resource names, the scalars.
POOL_NAMES = (r9700_claim, apu_claim)
for needle, what in (
    ("qwen3.8-flash-next-radiance", "the served id"),
    ("gpu-radiance.default.svc.cluster.local:8000", "the peer URL (no /v1; gpu home since cf-160 C02)"),
    (r9700_claim, "the R9700 pool name (D21-renamed)"),
    (apu_claim, "the APU pool name"),
):
    # Pool needles carry a TRAILING BOUNDARY: the live R9700 pool is a prefix of the
    # tier this ticket retires, so a bare substring hit would bless a note that only
    # still names the retired pool.
    if needle in POOL_NAMES:
        if not re.search(re.escape(needle) + r"(?![0-9-])", rb):
            errs.append(f"the names block never names {what}: {needle!r} (as a live name, not as a prefix)")
    elif needle not in rb:
        errs.append(f"the names block never names {what}: {needle!r}")
# cf-160 C02 stale-hop guard: the pre-move gpu-ai-radiance hop URL may survive in
# the note ONLY on annotated lines (history prose) — an un-annotated live mention
# would re-publish a host the relocation retired.
for ln in rb.splitlines():
    if "gpu-ai-radiance.default" in ln and not re.search(r"(?i)cf-160|formerly|was|pre-move|histor|relocat|re-pin|retired", ln):
        errs.append(f"an UN-annotated gpu-ai-radiance peer URL survives (line: {ln.strip()[:90]!r}) — annotate-never-rewrite allows the history line, silence does not")

# Triple digest ledger, PAIRED across surfaces (chunk T3; cf-161 C02: the pair
# is the testlib's pin trio constants, injected above — era law intact;
# [2026-12-07 cf-161 D39-A, dated: those constants are the 2.6.0 trio now —
# owner ruling A moved the pin, the chart values ledger is the authority this
# arm mirrors, and the 2.4.1 pair is the cited era. The runbook NOTE's Engine
# image row must carry the same trio — the note-cite leg rides the note lane]):
MANIFEST = rad_manifest
INDEX = rad_index
for where, hay in (("the runbook", rb), ("the radiance chart", rc_text)):
    if MANIFEST not in hay:
        errs.append(f"{where} lacks the full amd64 image-manifest digest {MANIFEST[:16]}…")
    if INDEX not in hay:
        errs.append(f"{where} lacks the full index digest {INDEX[:16]}…")
if "sha256:6437c74f" not in rb:
    errs.append("the runbook lacks the plugin image digest 6437c74f… (the flip-wave pin ledger)")
if "sha256:6437c74f" not in ac_text:
    errs.append("the amd-gpu chart values lack the plugin digest ledger (the pairing authority)")
elif not re.search(r"sha256:6437c74f[0-9a-f]{56}", ac_text):
    errs.append("the amd-gpu chart digest is truncated (64-hex ledger form required, not the research prefix)")
for where, hay in (("radiance chart", rc_text), ("amd-gpu chart", ac_text)):
    if "renovate: datasource=docker" not in hay:
        errs.append(f"the {where} pin has no renovate docker comment (the pairing the runbook's ledger must mirror)")

# Polarity needles (Q2 higher-wins) in BOTH runbook and catalog:
if not re.search(r"(?i)(higher[^\n]{0,40}(wins|priority)|9/5/1)", rb):
    errs.append("the runbook never states radiance's higher-wins polarity (the flip of the retired vLLM 1/5/9 — Q2)")
for v in ("9", "5", "1"):
    if not re.search(rf"(?i)priority[^\n]{{0,40}}\b{v}\b", rb):
        errs.append(f"the runbook never names the radiance priority value {v} (urgent/default/low under higher-wins)")
cat_flat = re.sub(r"\s+", " ", cat_text)
for row, prio in (("qwen3.8-flash-next-radiance-urgent", 9), ("qwen3.8-flash-next-radiance-low", 1)):
    if row not in cat_flat:
        errs.append(f"the catalog has no {row} row (C05 must land before this suite's bar)")
    else:
        m = re.search(re.escape(row) + r".{0,260}?priority[^\n]{0,6}?(\d+)", cat_flat)
        if not m or int(m.group(1)) != prio:
            errs.append(f"catalog {row} body.priority is not {prio} (radiance rows 9/5/1, Q2 — a 1/5/9 port fails HERE)")

# The five step-0 gates (a)-(e) present BY NAME + the sysfs receipts + the
# fallback-trap tree (R6-Q4-5 a; the decision tree records both remedies).
m0 = re.search(r"(?m)^#{1,6}\s*(Step\s+)?0(?=[.: \t—–-]|$).*?(?=^#{1,6}\s*(Step\s+)?1(?=[.: \t—–-]|$))", rb, re.S | re.M)
if not m0:
    errs.append("no step-0 section to search for the (a)-(e) gates")
else:
    sec = m0.group(0)
    for letter in "abcde":
        if not re.search(rf"\({letter}\)", sec):
            errs.append(f"step-0 gate ({letter}) missing by name")
    if not (("/sys/module/amdgpu" in sec and "revision" in sec) or ("device" in sec and "revision" in sec and "sysfs" in sec)):
        errs.append("gate (a) lacks the sysfs device/revision receipt path")
    if not re.search(r"(?i)fallback", sec) or not re.search(r"(?i)decision tree", sec):
        errs.append("the fallback trap + decision tree are not in step-0 (unknown revision -> bare amd.com/gpu; remedies: pin the claim by the materialized name / fix the flip list)")
    if not re.search(r"(?i)request.?sum|allocatable", sec):
        errs.append("gate (b) lacks the request-sum arithmetic (the Pending-by-design gate)")
    # C12 AC4 (amendment): the step-0(b) sum moves with the scalar — the
    # 64+64+4=132 era and the 96-draft pair are BOTH dead arithmetic; the
    # §D6.2 terms are UP 110+64+6.3 = 180.3 > 125.08 (designed Pending) and
    # DOWN 110+4.125+1.158 = 115.28 <= 125.08 (9.80 GiB free).
    if not re.search(r"110\s*\+\s*64\s*\+\s*6\.3|180\.3[^.\n]{0,40}125\.08", sec):
        errs.append("gate (b) still lacks the C12-amendment strata-UP sum (110+64+6.3 = 180.3 > 125.08 — the designed Pending restated at 110)")
    if not re.search(r"115\.28|110\s*\+\s*4\.125", sec):
        errs.append("gate (b) lacks the C12-amendment strata-DOWN schedulability (110+4.125+1.158 = 115.28 <= 125.08 — §D6.2's exact live terms)")
# Belt-and-braces PCI assert survives (D18 — gate (e) in the R6-Q4-5 numbering):
if not re.search(r"(?i)belt.and.braces", rb) or "gfx1201" not in rb:
    errs.append("the belt-and-braces PCI/gfx1201 startup assert (R6-Q4-5 e) is not recorded")
# C08 T-B/T-E (amendment): the names' PROVENANCE moved to the patched table —
# the doc must say so (receipts + the mount-stops-applying watch).
if not re.search(r"(?i)patched[- \t]table|amdgpu\.ids", rb):
    errs.append("the runbook never names the patched-table/amdgpu.ids provenance (D24: the gate-(a) "
                "receipts now derive the R9700 pool name THROUGH the ConfigMap'd table)")
if not re.search(r"(?i)watch[\n]{0,160}(ids|mount|lookup|baked)|ids[\n]{0,80}(path|lookup)[\n]{0,120}(watch|baked|falls? back|stops? applying)", rb):
    errs.append("the mount-stops-applying WATCH sentence (image IDs-path move => baked name returns "
                "=> claim Pending; receipts catch it) is missing (C08 T-E)")

if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  if [ "$rc" -ne 0 ]; then
    fail "T3: names/digests/polarity/gates contract violated (C06 T3 — diagnostics above)"
  fi
  ok "T3: names block complete (served id, peer URL, both pool names), the triple digest ledger pairs runbook<->charts<->renovate comments, higher-wins 9/5/1 in runbook AND catalog, the five step-0 gates (a)-(e) present by name with the sysfs receipts + fallback-trap decision tree + request-sum Pending gate, and the belt-and-braces gfx1201 assert"
fi

# --- T4: research citations resolve into this folder's RESEARCH.md ---------------
if want t4; then
  [ -f "$RUNBOOK" ] || fail "T4: $RUNBOOK missing (see T1)"
  [ -f "$RESEARCH" ] || fail "T4: $RESEARCH missing (the plan-folder research record)"
  if ! python3 - "$RUNBOOK" "$RESEARCH" <<'PY'
import re, sys
doc = open(sys.argv[1]).read()
research = open(sys.argv[2]).read()

rq = {int(m.group(1)) for m in re.finditer(r"(?m)^## RQ([0-5]) —", research)}
m_r6 = re.search(r"(?m)^## R6 —", research)
r6_part = research[m_r6.start():] if m_r6 else ""
r6q = {int(m.group(1)) for m in re.finditer(r"(?m)^### R6-Q([1-5]) —", r6_part)}
# C08 (§R7): the R7 part runs from its heading to EOF (it is the tail round).
m_r7 = re.search(r"(?m)^## §?R7", research)  # heading carries the § literally (## §R7 —)
r7_part = research[m_r7.start():] if m_r7 else ""
r7q = {int(m.group(1)) for m in re.finditer(r"(?m)^### R7-Q([0-9]+) —", r7_part)}

def numbered_items(t):
    return len(re.findall(r"(?m)^\d+\.\s", t))

m_oq = re.search(r"(?m)^## Open questions .*$", research)
oq_block = ""
if m_oq:
    rest = research[m_oq.end():]
    stop = re.search(r"(?m)^(## |RESULT)", rest)
    oq_block = rest[: stop.start() if stop else len(rest)]
main_oq = numbered_items(oq_block)
m_r6oq = re.search(r"(?m)^### R6 — Open questions.*$", r6_part)
r6_oq = 0
if m_r6oq:
    rest = r6_part[m_r6oq.end():]
    stop = re.search(r"(?m)^(### |RESULT)", rest)
    r6_oq = numbered_items(rest[: stop.start() if stop else len(rest)])

def r6q_rows(q):
    m = re.search(r"(?m)^### R6-Q%s —.*?(?=^### |\Z)" % q, r6_part, re.S)
    if not m:
        return set()
    return {int(mm.group(1)) for mm in re.finditer(r"(?m)^\|\s*(\d+)\s*\|", m.group(0))}

cites = []
for m in re.finditer(r"(?<![A-Za-z0-9])RQ\s*([0-5])", doc):
    cites.append(("RQ", int(m.group(1)), None))
for m in re.finditer(r"(?<![A-Za-z0-9])R6\s*[-–]\s*Q\s*([1-5])(?:\s*[-–]\s*(\d+))?", doc):
    cites.append(("R6Q", int(m.group(1)), int(m.group(2)) if m.group(2) else None))
for m in re.finditer(r"(?<![A-Za-z0-9])R7\s*[-–]\s*Q\s*([0-9]+)(?:\s*[-–]\s*(\d+|[A-Za-z]+))?", doc):
    cites.append(("R7Q", int(m.group(1)), None))
for m in re.finditer(r"§\s*R7(?![\w-])", doc):
    cites.append(("S7", None, None))
for m in re.finditer(r"§\s*R6(?![\w-])", doc):
    cites.append(("S6", None, None))
for m in re.finditer(r"(?<![A-Za-z0-9])R6\s+OQ\s*(\d+)", doc, re.I):
    cites.append(("R6OQ", None, int(m.group(1))))
for m in re.finditer(r"(?<![A-Za-z0-9-])OQ\s*(\d+)", doc, re.I):
    if not re.search(r"R6\s*[-–]?\s*$", doc[max(0, m.start() - 6):m.start()], re.I):
        cites.append(("OQ", None, int(m.group(1))))

if not cites:
    sys.exit("the runbook cites NO research heading — C06 AC2: every number traces to RESEARCH "
             "(incl. §R6 citations) or the shipped values, none to the card guide")

errs = []
for kind, n, extra in sorted(set(cites), key=lambda c: (c[0], c[1] or 0, c[2] or 0)):
    if kind == "RQ":
        if n not in rq:
            errs.append(f"RQ{n}: no '## RQ{n} —' heading in RESEARCH.md (stale pointer)")
    elif kind == "R6Q":
        if n not in r6q:
            errs.append(f"R6-Q{n}: no '### R6-Q{n} —' heading in the §R6 block")
        elif extra is not None and extra not in r6q_rows(n):
            errs.append(f"R6-Q{n}-{extra}: no table row {extra} inside '### R6-Q{n}'")
    elif kind == "R7Q":
        if n not in r7q:
            errs.append(f"R7-Q{n}: no '### R7-Q{n}' heading in the §R7 block")
    elif kind == "S7":
        if not m_r7:
            errs.append("§R7: RESEARCH.md has no R7 section")
    elif kind == "S6":
        if not m_r6:
            errs.append("§R6: RESEARCH.md has no R6 section")
    elif kind == "R6OQ":
        if extra > r6_oq:
            errs.append(f"R6 OQ{extra}: the R6 residual list has only {r6_oq} numbered items")
    elif kind == "OQ":
        if extra > main_oq:
            errs.append(f"OQ{extra}: the main open-questions list has only {main_oq} numbered items")

if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  then
    fail "T4: a research citation in the runbook does not resolve (C06 AC2 — stale pointer, diagnostics above)"
  fi
  ok "T4: every RQ/R6-Q(-row)/§R6/OQ reference in the runbook lands on a real heading of this folder's RESEARCH.md incl. the §R6 block"
fi

# --- T5: the step content the chunk names ----------------------------------------
if want t5; then
  [ -f "$RUNBOOK" ] || fail "T5: $RUNBOOK missing (see T1)"
  rc=0
  python3 - "$RUNBOOK" <<'PY' || rc=$?
import re, sys
rb = open(sys.argv[1]).read()
errs = []

def need(pattern, where, flags=0):
    if not re.search(pattern, rb, flags):
        errs.append(f"step content missing in {where}: pattern {pattern!r}")

def need_lit(needle, where):
    if needle not in rb:
        errs.append(f"step content missing in {where}: {needle!r}")

# The 66 GiB-class first load (the peer-timeout rationale restated, C04):
need(r"66 GiB", "the cold-load marker (first request is minutes-class)")
# The x4 prefill band at the 55k class (RESEARCH Serving envelope receipts):
need(r"450\s*[–—-]\s*600", "the x4 prefill band 450-600 tok/s")
need(r"55k", "the @55k class the prefill band is quoted at")
# The pinned-RAM cap of this host:
need_lit("120.6", "the pinned cap (GiB) the host-prep arithmetic rides on")
# The refusal ladder at the SINGLE scalars (OQ3 closes here): pool steps, ctx
# steps, and the mutually-exclusive prefix tier ONLY as last resort with
# explicit owner sign-off (documented-option marks, never shipped-value).
need(r"40000", "the ladder DOWN pool rung (43000 -> 40000)")
need(r"36000", "the ladder DOWN pool rung (40000 -> 36000)")
need(r"128K|131072", "the ladder DOWN ctx rung (200K -> 128K)")
need(r"64K|65536", "the ladder DOWN ctx rung (128K -> 64K)")
need(r"(?i)last[ -]resort", "the prefix-cache tier marked LAST resort")
need(r"(?i)owner sign.?off", "the prefix-tier fallback requires explicit owner sign-off, recorded")
need(r"(?i)(ladder up|64 ?Gi[^.\n]{0,80}(72|80|96))", "the guaranteedMemoryGi ladder UP (64 -> 72/80/96 while strata is down)")
# /health startup probes, never a model endpoint (probe law, gotcha 10):
need(r"(?i)startup[^\n]{0,60}/health", "the /health startup probe")
if re.search(r"(?i)(probe|healthcheck)[^.]{0,80}/v1/models", rb):
    errs.append("a /v1/models PROBE appears — probe law: /health only (it triggers loads)")
# Absence bars (verbatim, no exception window in the runbook — unlike the TP2 doc):
if "--expert-vs-cache-ratio" in rb:
    errs.append("--expert-vs-cache-ratio (stale guide flag) shipped into the runbook at all")
if re.search(r"radiance\s+serve\b", rb, re.I):
    errs.append("a 'radiance serve' VERB token — the engine has no serve verb (RQ0)")
# The Pending-by-design handshake line (Q10/D17: 64+64+4 > 125.08 beside live
# strata is the designed state, radiance PENDING until the owner scales down):
need(r"(?is)pending[^\n]{0,200}(scale.?down|by design|handshake)|(scale.?down|by design|handshake)[^\n]{0,200}pending",
     "the Pending-by-design scale-down handshake")
# The 8-session gate at FULL sizing (RESEARCH OQ3 closes here):
need(r"(?i)(8.concurrent|8.session|eight.session)[^\n]{0,120}(gate|hold|start|concurrent)|(gate[^\n]{0,60}8 concurrent)",
     "the 8-session gate at full sizing")
# cf-144 C01 era re-pin: the gate's cache LEVER moved with the profile — the
# kv-resident 32768 mirror (the single-card shape) is retired and the
# prefix-cache tier ships (P04 "tier back, mirror gone"). The [^.]-window is
# wrap-safe across the doc's line breaks. [2026-12-03 D26, dated: the needle
# figure re-pins 4096 -> 16384 with the ruled flash-tier raise (U-29) — it
# re-derives from the T2 equality diagnostic, which names exactly the block's
# moved mib and the added prefix-cache-ttl 0 keys; the equality leg already
# guards TTL (a missing or re-valued rendered key breaks it), so no new
# needle: a static 4096 here would incidentally match checkpoint-interval's
# 4096 through the wrap window, which is why the re-pin is mandatory, not
# cosmetic.]
need(r"(?is)prefix[ \t-]cache[^.]{0,220}16384|16384[^.]{0,220}prefix[ \t-]cache",
     "the TP2 cache lever the 8-session gate exercises (prefix tier at 16384 since D26; the kv-resident 32768 era retired at cf-144 P04)")
# The polarity live-check (Q2) — metric names make it falsifiable:
need_lit("radiance:num_requests_preempted", "the preemption metric (higher-wins proof, step 8)")
need(r"(?i)429[^\n]{0,60}retry.?after|retry.?after[^\n]{0,60}429", "the 429 + Retry-After at --max-queued-requests depth")
# The image smoke leg (Q8) — retire-on-failure is the sanctioned rollback:
need(r"(?i)image[^\n]{0,80}(leg|smoke|request)|smoke[^\n]{0,60}image", "the IMAGE-request smoke leg (step 9)")
need(r"(?i)retire[^\n]{0,160}(input|image|catalog)|(input|image|catalog)[^\n]{0,160}retire",
     "the image-leg failure retires the catalog input:image claim (one-row edit, recorded)")
# ≥1 honest-envelope line (the x4 wall idle sessions re-pay):
need(r"(?i)honest[ -]envelope|re.?prefill[^\n]{0,120}(x4|wall)|(x4|wall)[^\n]{0,120}re.?prefill",
     "the honest-envelope line (kv-resident excludes the prefix tier; idle re-prefill pays the x4 wall)")
# Restore-back (step 10, Q10): strata scaled UP, runner route verified serving
# again — the loop literal survived the whole ticket (Q5/Q4):
need(r"(?i)restore", "the restore-back step")
need_lit("qwen3.8-flash-next-strata-q4", "the runner route string (re-verified after restore)")
# The lockstep-revert rollback law (R6-Q4-4, step 11): ONE git revert of the
# flip wave; the plugin revert and the llama-swap flip NEVER split:
need_lit("git revert", "the rollback recipe")
need(r"(?i)lockstep", "the lockstep-revert law")
need(r"(?i)never split|must revert in lockstep", "the never-split prohibition for the plugin+llama-swap pair")
# The owner protocol steps (Q10 verbatim, step 3): the exact kubectl scale
# recorded for convenience + the RSS/workingSet receipt for the owner's
# metrics window:
need(r"kubectl[^\n]*scale[^\n]*strata[^\n]*0|kubectl scale deployment[^\n]*--replicas=?[^\n]*0", "the owner-executed scale-down command (documented, never scripted by the repo)")
need(r"(?i)(rss|working.?set)[^\n]{0,120}(before|after|delta|record)", "the RSS/workingSet recording for the owner's metrics file")
# Staging readability trap (step 4): sha256sum vs ledger + the loud permission
# first-trap of the non-privileged class:
need_lit("sha256sum", "the landed-pack verification (step 4)")
need(r"(?i)25aff8c9", "the pack lfs sha the receipt compares against (cf-161 C02: the IQR-V4 replacement pack; the 0af5e9… pointer is the startup-refused 1.x trunk)")
# C09 AC4 (red-first until the docs sweep lands): the step-2 flip-wave watch
# gains the COMMAND receipt line and the crashloop consequence — the live
# defect class the runbook must disambiguate (Pending AFTER this fix means
# the plugin is not Running, NOT a name defect).
need_lit("Command: /root/k8s-device-plugin", "the step-2 describe-pod receipt (the C09 command rides the watch)")
need(r"(?i)describe[ \t][^\n]{0,120}device-plugin", "the kubectl describe receipt target")
need(r"(?i)(crashloop|crash-loop|crashlooping)[^.]{0,300}(advertise|advertised|pending)|(no node advertises|pools un-advertised)[^.\n]{0,300}",
     "the consequence line: while the plugin crashloops NO node advertises the pools and radiance + the gpu-ai llama-swap pod sit Pending (§D1.1)")
need(r"(?i)not a name defect", "the Pending-disambiguation clause (Pending after the fix = plugin not Running, not the name)")
# C10 AC5 (red-first until the doc sweep lands): the outage's three truths —
# the bare-pool assert is COUNT 0 (kubelet retention keeps the key at zero,
# §D2.2), a THIRD Pending class exists (plugin healthy, pools up, carrier
# defect — check valuesObject vs service file, §D2.6.7), and step 3's memory
# handshake does NOT restore the router (that needs the C10 merge+sync;
# §D2.4 numbers ride the line).
need(r"(?i)(capacity|count) 0|carries[^.\n]{0,80}zero", "the count-0 reading of the bare amd.com/gpu residue (§D2.2 retention — 'absent' was the wrong word, capacity-0 is the live truth)")
need(r"(?i)insufficient[ \t]*amd\.com/gpu", "the third-class Pending symptom line (bare claim at a capacity-0 pool)")
need(r"(?i)valuesobject", "the third-class diagnostic: diff the live Application's valuesObject against the service file")
need(r"(?i)step 3[^.\n]{0,120}(does not|won't)[^.\n]{0,120}router|(does not|won't)[^.\n]{0,60}restore[^.\n]{0,60}router", "the outage truth: step 3 (strata scale-down) does NOT restore the router before the C10 sync")
# C12 AC4 (amendment) re-pin: the 65.158/59.92/4.08 trio priced the 64Gi
# PAIR, the 96-draft pair died with the owner ruling — the suite demands the
# §D6.2 sums (red today: 180.3/115.28/9.80 all absent from the shipped doc).
need(r"(?i)110\s*\+\s*64\s*\+\s*6\.3|180\.3[^.\n]{0,40}125\.08",
     "the C12-amendment designed-Pending arithmetic while strata is UP (110+64+6.3 = 180.3 > 125.08)")
need(r"(?i)110\s*\+\s*4\.125\s*\+\s*1\.158|115\.28|9\.80 ?GiB free|9\.80 GiB",
     "the C12-amendment schedulability while strata is DOWN (115.28 <= 125.08, 9.80 GiB free — 22.8 was the dead 96-draft figure)")
# C13 AC1 — SAME-WAVE FIGURE (the §12.10 vocabulary-vs-grammar lesson applied
# to our OWN numbers): the 200m half stays exactly as §D4 measured it; the
# 1000m half is CORRECTED to §D4's own bound 30–70 ÷ 5 ⇒ ~5.8–13.6 min
# (single-threaded busybox, one core is the whole gain, D30(6)) — the drafted
# "8–23" was §D4.4's UN-QUOTED counterfactual (an unthrottled core on a
# FULL-FEED disk) re-used as if cap-bound, ~1.5× wrong. Deliberately TWO
# separate arms (not one alternation): a doc that restored "8–23" alongside
# tens-of-minutes/30–70 would satisfy any single-armed form — the stale figure
# must have NO satisfaction token left. The prose and these arms move in ONE
# wave (C13); the arms REDD the stale shape (teeth re-proven, §12.13).
need(r"(?i)30\s*[–—-]\s*70 ?(min|minutes)",
     "the §D4 MEASURED 200m envelope half (30–70 min — stays as-is per AC1)")
need(r"(?i)5\.8\s*[–—-]\s*13\.6 ?(min|minutes)?",
     "the C13-corrected 1000m envelope half (~5.8–13.6 min = 30–70 ÷ 5, D30(6) — '8–23' was the un-quoted counterfactual, not a cap-bound figure)")

# cf-144 C01 — the TP2 receipt needles (chunk T5 list + the block-scope
# bars). Designed-RED against the TP1 tree, green when the C01 doc re-pin
# lands. The shipped block re-derivation is T2's equality; the bars here are
# the TP2 FORMS of step-0/step-7 receipts the owner runs after the flip.
blocks144 = re.findall(r"```[^\n]*\n(.*?)```", rb, re.S)
shipped144 = [b for b in blocks144 if "--served-model-name qwen3.8-flash-next-radiance" in b]
if len(shipped144) == 1:
    block = shipped144[0]
    if "--tp-wire" not in block or "wht6" not in block:
        errs.append("the shipped args block carries no `--tp-wire wht6` — the TP2 recipe's pure-add "
                    "flag (P04; a block missing it is not the §7 profile)")
    if "--kv-resident" in block:
        errs.append("--kv-resident survived IN the shipped args block — TP2 polarity: tier back, "
                    "mirror gone (P04/ABSENT_FLAGS); prose may NAME the retired lever, the block may not ship it")
else:
    errs.append("TP2 bars need EXACTLY ONE shipped-args block (see T2)")
flat144 = " ".join(rb.split())
def need144(pattern, where):
    if not re.search(pattern, flat144):
        errs.append(f"TP2 receipt needle missing in {where}: {pattern!r}")
need144(r"(?i)ReBAR[^\n]{0,160}size\s*=\s*32G[^\n]{0,120}(both|per)[ \t-]?cards?",
        "gate-(e)/step-0 TP2 form: the ReBAR receipt stated as `size=32G` on BOTH cards (doc §10 item 1 — P2P-critical)")
need144(r"(?i)(7551/C0|0x7551)[^\n]{0,160}(× ?2|x ?2|both|two|second)",
        "gate-(a) TP2 form: the (device,revision) receipt runs on BOTH R9700s (7551/C0 x2 expected — EXPLORE §0: card2 is the same pair)")
need144(r"amd\.com/gpu-r9700(?![0-9-])[\"']?[ \t]*:[ \t]*[\"']?2\b",
        "the node-status assert on the live pool at 2 (gate-(a) TP2 form)")
need144(r"amd\.com/gpu-8060s[\"']?[ \t]*:[ \t]*[\"']?1\b",
        "the node-status assert `amd.com/gpu-8060s: 1` beside the pool-2 line")
need144(r"(?is)(startup[ \t-]report|STARTUP REPORT|boot report)[^.]{0,400}(p2p|tp[ \t-]wire|wire lines)[^.]{0,400}under[ \t-]load|(under[ \t-]load|sample under load)[^.]{0,400}(p2p|tp[ \t-]wire|wire lines)",
        "the startup-report P2P/tp-wire lines captured UNDER LOAD (idle links park at Gen1 — the cold read misreports, doc §8)")
need144(r"(?is)power[ \t-]cap[^.]{0,200}OPEN|OPEN[^.]{0,200}power[ \t-]cap",
        "the ~120 W power-cap OPEN item (doc §3 OPEN — measured in the TP2 acceptance run, expectation not claim)")
need144(r"(?is)pinned[^.\n]{0,40}burst[^.]{0,360}(≥ ?15|>= ?15|\b15) ?GiB|(≥ ?15|>= ?15|\b15) ?GiB[^.]{0,360}pinned[^.\n]{0,40}burst",
        "the prefix-tier pinned-burst watch (>=15 GiB genuinely free — the Wilde OOM class now that the tier SHIPS, P04/doc §7)")
need144(r"(?is)(/dev/shm|shm|shared-memory)[^.]{0,260}(two[ \t-]ranks?|TP2)[^.]{0,260}(receipt|first[ \t-]boot)|(first[ \t-]boot|receipt)[^.]{0,260}(/dev/shm|shm|shared-memory)[^.]{0,260}(two[ \t-]ranks?|TP2)",
        "the shm 2Gi two-rank envelope receipt item (OQ-G ruling 'Accept 2 GiB + receipt': the value stays, the boot confirms it)")
# C13 AC4 (§D7/D31, live-object law): step 3's "suspend selfHeal / resume
# auto-sync" machinery is MOOT-AND-WRONG — 0/7 gpu-ai Applications carry
# `automated` (LIVE Application reads, NOT the template: D31's class law) and
# the real hazard is that ANY sync, manual included, re-applies git over
# hand-edits (the 16:29:51Z click wiped the 94 hand-edit; strata's replicas:0
# survives only while gpu-ai-llama-swap stays UNSYNCED). Arms in the MAJOR-1
# mechanism (§12.9): instructions are test surface; prose EXPLAINING the dead
# machinery stays admissible via the correction-word exemption.
m3s = re.search(r"(?m)^#{1,6}\s*(?:Step\s+)?3(?=[.: \t—–-]|$).*?(?=^#{1,6}\s*(?:Step\s+)?4(?=[.: \t—–-]|$))", rb, re.S)
m6s = re.search(r"(?m)^#{1,6}\s*(?:Step\s+)?6(?=[.: \t—–-]|$).*?(?=^#{1,6}\s*(?:Step\s+)?7(?=[.: \t—–-]|$))", rb, re.S)
m10s = re.search(r"(?m)^#{1,6}\s*(?:Step\s+)?10(?=[.: \t—–-]|$).*?(?=^#{1,6}\s*(?:Step\s+)?11(?=[.: \t—–-]|$))", rb, re.S)
# (a) the dead suspend/resume machinery may never return AS AN INSTRUCTION:
for _i, _ln in enumerate(rb.splitlines()):
    if re.search(r"(?i)(suspend|resume)[^\n]{0,80}(auto-?sync|self-?heal)", _ln) and \
       not re.search(r"(?i)wrong|moot|no longer|never existed|no auto|not a defect|refut|supersed|removed|stale|misleading|did not exist|nothing to", _ln):
        errs.append(f"line {_i+1} INSTRUCTS a suspend/resume of auto-sync or selfHeal — §D7 proved 0/7 gpu-ai apps carry `automated` (live reads); nothing exists to suspend or resume — the line must go, or carry the correction word (AC4/D31): {_ln.strip()[:90]!r}")
# (b) the step-3 replacement guard (§D7.4(1)):
if not (m3s and re.search(r"(?i)(do ?NOT|never|avoid)[^.]{0,120}sync[^.]{0,90}gpu-ai-llama-swap|sync(ing)?( of)?[^.]{0,90}gpu-ai-llama-swap[^.]{0,90}(while|resurrect|re-appl|restore)", m3s.group(0))):
    errs.append("step 3 lacks the don't-sync guard: syncing gpu-ai-llama-swap mid-window re-renders strata at replicas:1 and re-creates the outage (any sync re-applies git over hand-edits — §D7.4(1), AC4)")
# WRAP-SAFE gaps ([^.] not [^.\n]) — markdown prose wraps; the C10 MAJOR-1
# lesson applied to the arms THIS round authors.
if not (m3s and re.search(r"(?i)OutOfSync[^.]{0,160}(expected|is the parked|parked|by design)", m3s.group(0))):
    errs.append("step 3 does not state OutOfSync-through-the-window is EXPECTED — the red-ish marker IS the parked scale-down, not a defect to 'fix' with a Sync click (AC4)")
# (c) step-10 restore ordering (§D7.4(4)(b)):
if m10s:
    s10 = m10s.group(0)
    if not re.search(r"(?i)sync[^.]{0,80}restore moment|restore moment[^.]{0,80}sync", s10):
        errs.append("step 10 does not state the sync of gpu-ai-llama-swap IS the restore moment ('resume auto-sync' deleted — there is nothing to resume; AC4)")
    # radiance-LEAVES-NODE phrases specifically (a bare "110 ... scale" in the
    # either/or intro is not the ordering statement — tightened at authoring
    # when the intro's "110 ... strata back up" prose matched the loose form).
    off = re.search(r"(?i)radiance[^.]{0,60}(off the node|request off|leaves the node|scaled? down|scale-down)", s10)
    syn = re.search(r"(?i)sync[^.]{0,60}gpu-ai-llama-swap|bring(ing)? strata back", s10)
    if off and syn and off.start() > syn.start():
        errs.append("step 10 reaches the strata/sync step BEFORE radiance's 110 request leaves the node — the sequence is (1) radiance off, (2) THEN strata back and/or the sync (AC4's restore law)")
else:
    errs.append("no step-10 section found for the restore-ordering guard (AC4)")
# (e) the :486 residual-clause fold (AC4 names it with its replacement):
if re.search(r"(?i)selfHeal included", rb):
    errs.append("'(re-check step 3, selfHeal included)' survives — there is no selfHeal in the step to re-check; the clause must read '...and whether anyone Synced gpu-ai-llama-swap' (C13 AC4 :486)")
# (d) AC5 step-6 capture keys — the §R8-Q4 receipt list as the 8-session gate's
# proof-of-presence (three tokens AC5 NAMES; memory.events/MemAvailable/
# buddyinfo-compact/71–78 window deliberately NOT pinned — the AC's needle
# sentence enumerates exactly these three, and §12.13 records the no-sprawl
# decision).
if m6s:
    s6 = m6s.group(0)
    for pat, tok in (
        (r"memory\.peak", "memory.peak (the ≤100 cap receipt)"),
        (r"oom_kill", "oom_kill = 0 (the no-kill proof)"),
        (r"(?i)file[^.]{0,26}(≈|~|<=|<)\s*0|file[^.]{0,40}falsif", "cgroup file ≈ 0 — the O_DIRECT falsifier (D30(3))"),
    ):
        if not re.search(pat, s6):
            errs.append(f"step 6's 8-session gate lacks the §R8 capture key {tok} (AC5 receipt list)")
else:
    errs.append("no step-6 section found for the §R8 capture-key receipt list (AC5)")
# C10 review-r1 MAJOR-1: owner-facing commands in docs ARE test surface — pin
# the RUNNABLE SHAPE of the third-class Application read, not the word. Live-
# proven wrong axes were (ns) argocd — no such namespace on ai-gpu, the
# Applications live in default — and sources[0], which is the ref:services
# git source with no helm key (appset-charts.yaml:53-71); the valuesObject is
# on source [1]. Pins: the command exists with the right ns + index, and no
# command anywhere in the doc keeps the broken shapes (prose WARNING about
# them is explicitly allowed — the doc explains the wrong form it replaced).
need(r"kubectl[^\n]*-n[ \t]+default[ \n]*[^\.]{0,80}get[ \t]+application",
     "the third-class read COMMAND must target namespace default")
need(r"sources\[1\]\.helm\.valuesObject",
     "the chart source is sources[1] — the read must carry that index (jsonpath form)")
bad_ns = [ln for ln in rb.splitlines() if re.search(r"kubectl[^\n]*-n[ \t]+argocd", ln)]
if bad_ns:
    errs.append("a kubectl line commands -n argocd (no such namespace on ai-gpu — the read errors): " + bad_ns[0][:100])
if re.search(r"sources\[0\]\.helm", rb):
    errs.append("sources[0].helm appears anywhere: source [0] is the ref:services git source, NO helm key — the jsonpath would print empty")

if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  if [ "$rc" -ne 0 ]; then
    fail "T5: the step content is incomplete (C06 T5 marker set — diagnostics above)"
  fi
  ok "T5: markers present (66 GiB-class first load, 450-600 @55k, 120.6 pin cap, the C12 110-based sums (180.3/115.28/9.80) + the cf-144 TP2 receipt set (tp-wire in / kv-resident out of the block, ReBAR size=32G both cards, gate-(a) x2, pool-2 + 8060s-1 asserts, under-load P2P/wire capture, power-cap OPEN, pinned-burst 15 GiB watch, shm two-rank receipt) + the C13 two-half envelope (30–70 / 5.8–13.6) + the §D7 don't-sync guard (suspend machinery barred, OutOfSync-expected, restore ordering) + the AC5 step-6 capture keys, the ladder rungs marked documented-option with the prefix-tier last-resort owner-sign-off, /health startup with the /v1/models probe bar, no serve verb / no stale flag at all, Pending-by-design handshake, the 8-session gate, the preempted-metric + 429/Retry-After polarity proof, the image smoke leg with its retire-on-failure clause, an honest-envelope line, the restore-back step naming the runner route, the lockstep-revert rollback, the owner scale command + RSS receipts, the staging sha256 receipt)"
fi

printf 'PASS: radiance runbook contract checks (%d ok)\n' "$checks"
