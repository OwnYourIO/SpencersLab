#!/usr/bin/env bash
# cf-143 C07 — the naming-wave contract suite (chunks/C07.md Tests bullet 3,
# legs n1-n4 + the workflow deliverable the chunk's file scope names).
#
# The wave makes the R9700/APU claim deterministic BY NAME ON GPU-AI (owner
# Q9 ruling + B1 shield, DECISIONS D18/D19/D21): a vendored charts/amd-gpu
# (upstream 0.22.0 + the ~10-line args hook) runs the plugin at 1.31.0.12
# with -resource_naming_strategy=product; the gpu-ai-amd-gpu Application
# switches source repo->git-path with IDENTICAL object names; llama-swap's
# gpu-ai render claims amd.com/gpu-8060s VIA ITS SERVICE-OVERLAY ADD and the
# gpu cluster claims the bare amd.com/gpu VIA ITS OWN OVERLAY ADD — the CHART
# default ships NO GPU claim (C10/D26: a tree-global claim cannot be retired
# per cluster — overlay nulls die in the ApplicationSet->Application
# valuesObject chain, §D2 live pair; extended resources take positive
# integers only, so 0 is no escape either; positive per-cluster ADDs are the
# carrier that survives. D21's INTENT stands verbatim: gpu bare, gpu-ai the
# named APU, a tree-global flip would strand live gpu-llama-swap).
#
# Re-scopes: C07 landing round made n2 the per-cluster flip needle and n3 the
# AC4 placement sweep; C10/D26 moved the CARRIER (chart claim-less, both
# claims live as per-cluster overlay ADDs — the null-retirement mechanism and
# the tree-global bare default are DEAD LAW, the same false-prose honesty
# pass that cleared values.yaml); the env-gated guard now accepts WAVE-A/B
# (zero-diff check) and WAVE-C (transfer check: chart bare 1->0 AND services/
# gpu 0->+ in ONE commit), plus the NON-FLIP class — claim-line multiset
# UNCHANGED per touched file, carrier files included (C15 repair: a
# claim-neutral wave is neutral wherever it lands). Comments/fixtures exempt
# by pattern; the
# off-parity fixture moved by EXACTLY the transferred 2 lines at C10's
# re-baseline (PROVENANCE era entry — the "zero lines" B1 claim is history).
#
# Designed-RED at test-write: every leg names the missing artifact (entry,
# flip, vendored chart, ledger). The n2 same-wave COMMIT leg runs only when
# review passes AMD_GPU_FLIP_COMMIT=<sha> (a git-show check is review-time
# by the chunk's own wording); the needle legs run standalone.
# State now (C07 landing test round): n1/n3/n4/n5 green on the landing tree;
# n2's needle legs green, the commit guard awaits the landing sha at review.
#
# cf-160 C01 amendment (2026-11-28, owner batched Q2): the per-cluster split
# becomes BOTH-CLUSTERS-PRODUCT-NAMING. gpu's charts.amd-gpu entry flips to the
# internal versionless git-path shape (the D21 shield retired FOR GPU, its
# gpu-ai half byte-kept), and gpu's llama-swap overlay ADD retires by
# DELETION — the gpu router renders CLAIM-LESS (the tree-global chart default;
# the two rejected claim shapes live in the ticket DECISIONS). WAVE-C's
# transfer direction flips with it: services/gpu bare line 1->0 and the entry
# repository->git-path, gpu-ai claim lines untouched (AC5). The pool NAMES and
# the carrier law (positive ADD, nulls die in the chain) are unchanged.
#
# The radiance-side cross-check (the claimed name == the ledgered pool) is
# C02's suite (test_resource_name_identity.py) — the n4 leg here asserts the
# ledger the C02 needle reads, deferring the join, per the chunk.
#
# Run from the repo root:
#   bash tests/services/amd-gpu-naming.sh            # n1..n5
#   bash tests/services/amd-gpu-naming.sh n2 n3      # subset
#   AMD_GPU_FLIP_COMMIT=<sha> bash tests/services/amd-gpu-naming.sh n2   # with the same-wave guard
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

VALS="${AMD_GPU_VALS:-services/gpu-ai/prod/values.yaml}"
SWAP_VALUES="${AMD_GPU_SWAP_VALUES:-charts/llama-swap/values.yaml}"
AMD_GPU_VALUES="${AMD_GPU_VENDORED_VALUES:-charts/amd-gpu/values.yaml}"
VENDORED="$AMD_GPU_VALUES"   # legacy alias: the file's path is stable across the C08 rewrite
APPSET="${AMD_GPU_APPSET:-charts/base/templates/appset-charts.yaml}"
WORKFLOW=".github_old/workflows/amd-gpu-render-tests.yaml"

# ---------------------------------------------------------------------------
# GPU RESOURCE-NAME CONSTANTS — the C08 lane RULING LANDED mid-round (D24:
# table-mount rename; the string the owner first asked is unreachable by any
# mechanism — §R7-Q1's code-constant prefix/domain law — so the pool carries
# the sanitizer's closest output below). THE ONLY bash-side name needles
# ticket-wide: any future lane move edits HERE and the marked block in
# charts/amd-gpu/tests/amd_gpu_testlib.py (the python canonical home), never
# needle archaeology. Conversion legs (C08 n2) are name-agnostic.
BARE_CLAIM="amd.com/gpu"                       # cf-143 C10: carried by the gpu overlay ADD; cf-160 C01
#                                                RETIRES that ADD (block deletion, not null —
#                                                D26 law) so the name is claimed NOWHERE while the
#                                                chart default stays claim-less. The NAME never
#                                                renames; retirement != rename (zero-stale below).
GPU_VALS="services/gpu/prod/values.yaml"
APU_CLAIM="amd.com/gpu-8060s"                  # frozen by the D24 ruling scope
R9700_CLAIM="amd.com/gpu-r9700"                # D21 (2026-11-22): patched ids-table product `r9700`
W7900_CLAIM="amd.com/gpu-w7900"                # cf-161 C04 (Q5 ruling 2026-11-30): the 7448/00 patched-table
#   pool the two TP1 radiance lanes repoint onto (compute-and-go; token `w7900`,
#   sanitizer-derived). A NEW name, never a retired-string target; python twin
#   in the amd_gpu_testlib marked block (the one edit site).
#   2026-11-22 rename (this ticket, owner ruling D21): the patched ids-table product
#   field becomes `r9700`, so this constant becomes "amd.com/gpu-r9700" in the C01
#   atomic wave — the python canonical home (amd_gpu_testlib.py) moves in the same
#   commit. Nothing below spells the pool whole outside these two lines.
# The tier being RETIRED by that wave. It is SPLIT so this file stays a clean
# subject for its own zero-stale arm and for the python AC4 sweep: a needle that
# carries the string whole is the residue the sweep exists to find (the
# vllm_testlib LEGACY_REF idiom). Split with a shell concatenation, never a
# variable that the value could round-trip through.
RETIRED_R9700_CLAIM="amd.com/gpu-r9700"-"1"
# `gpu-r9700` is a PREFIX of the retired name, so every prose-level needle built
# from a pool name carries a trailing boundary; without one a straggler reading
# the retired name false-greens a live-name search.
claim_rx() {  # $1 = literal to search -> ERE with dots escaped + trailing boundary
  printf '%s([^0-9-]|$)' "$(printf '%s' "$1" | sed 's/\./\\./g')"
}
# AC4's four scopes; `.agents/plans/` is history and stays outside by design.
AC4_SCOPES=(charts services tests .agents/notes)
# ---------------------------------------------------------------------------

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

skip() {
  printf 'skip: %s\n' "$1" >&2
}

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4 5; do WANT["n$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^n[1-5]$ ]] || fail "unknown check id '$a' (expected N1..N5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- n1: the service entry is internal-shape, datasource moved, name kept -------
if want n1; then
  [ -f "$VALS" ] || fail "n1: $VALS missing"
  python3 - "$VALS" <<'PY' || fail "n1: charts.amd-gpu entry is not the vendored internal shape (see diagnostics)"
import re, sys, yaml
text = open(sys.argv[1]).read()
doc = yaml.safe_load(text)
entry = (doc.get("charts") or {}).get("amd-gpu")
errs = []
if entry is None:
    errs.append("charts.amd-gpu entry ABSENT (the flip wave replaces the external entry, it does not delete the app)")
else:
    if "version" in entry or "repository" in entry:
        errs.append(f"entry still carries external keys {sorted(entry)} — internal shape = namespace + ServerSideApply only")
    if entry.get("namespace") != "default" or entry.get("ServerSideApply") != "true":
        errs.append(f'entry is {entry}, want {{namespace: default, ServerSideApply: "true"}} (SSA "true" kept: it helps the args field-ownership watch-once)')
# The datasource=helm pin comment for amd-gpu must be GONE (it migrates to the
# vendored chart's docker pin), and the entry's region comment records the move.
m = re.search(r"(?ms)^  amd-gpu:\s*$.*?(?=^\S)", text)
region = m.group(0) if m else ""
if "datasource=helm" in region or "rocm.github.io/k8s-device-plugin" in region:
    errs.append("the datasource=helm pin / repository line survived inside the amd-gpu entry region")
if not re.search(r"(?i)docker", region):
    errs.append("the entry comment does not record the datasource MOVE to the chart's docker pin (C07 task)")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  # cf-160 C01 half: gpu's charts.amd-gpu joins the internal shape — the
  # Application name gpu-amd-gpu is unchanged (same derivation, git-path
  # source), the external keys and the rocm repository line are GONE from the
  # file, and the entry's comment records the cf-160 pointer over the kept D21
  # history (annotate-never-rewrite — the shield's text survives, marked
  # superseded-for-gpu).
  python3 - "$GPU_VALS" <<'PY' || fail "n1 (cf-160): the gpu charts.amd-gpu entry is not the internal shape (see diagnostics)"
import re, sys, yaml
text = open(sys.argv[1]).read()
doc = yaml.safe_load(text)
entry = (doc.get("charts") or {}).get("amd-gpu")
errs = []
if entry is None:
    errs.append("charts.amd-gpu entry ABSENT on gpu — the flip replaces the external entry, it does not delete the app (the gpu-amd-gpu Application must keep rendering)")
else:
    if "version" in entry or "repository" in entry:
        errs.append(f"gpu entry still carries external keys {sorted(entry)} — version/repository retire together (versionless => git-path source)")
    if entry.get("namespace") != "default" or entry.get("ServerSideApply") != "true":
        errs.append(f'gpu entry is {entry}, want {{namespace: default, ServerSideApply: "true"}} (the gpu-ai C08 twin keeps SSA "true" for exactly the one-time field-ownership watch)')
if "rocm.github.io" in text:
    errs.append("the rocm.github.io repository line survives somewhere in services/gpu/prod/values.yaml (AC2: grep -n 'rocm.github.io' must come up empty, not just key-less)")
m = re.search(r"(?ms)^  amd-gpu:\s*$.*?(?=^\S)", text)
region = m.group(0) if m else ""
if "cf-160" not in region:
    errs.append("the gpu amd-gpu entry region carries no cf-160 pointer — the D21 shield must read as superseded-FOR-GPU at the site, not only in DECISIONS")
if "D21" not in region:
    errs.append("the gpu entry region dropped the D21 history text — annotate-never-rewrite: mark the gpu half retired, never delete the ruling being superseded")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  # The base appset template is the name-derivation evidence (identical
  # Application names gpu-ai-amd-gpu / gpu-amd-gpu after the source flips):
  grep -q 'name: "{{ `{{ .serviceName }}` }}-{{ `{{ .appName }}` }}"' "$APPSET" \
    || fail "n1: $APPSET no longer derives Application names as serviceName-appName — the gpu-ai-amd-gpu identity has no template evidence"
  grep -q 'hasKey . "version"' "$APPSET" \
    || fail "n1: $APPSET lost the internal-vs-external (version-key) source branch — git-path rendering for versionless entries is the flip's mechanism"
  ok "n1: BOTH clusters' charts.amd-gpu entries render internal (no version/repository, SSA \"true\", namespace default), the gpu flip carries its cf-160 pointer over kept D21 text, the helm-pin comment left services/ with the datasource-move recorded, and the base-appset name/path derivation is intact (C07 AC1/AC2 + cf-160 AC2/AC3)"
fi

# --- n2: the per-cluster carrier needles + same-wave guard ----------------------
# C10/D26 law, carried: the gpu-ai overlay ADDS amd.com/gpu-8060s (requests
# mirror included); the chart ships NO GPU claim; null retirements are DEAD
# (nulls are dropped by the ApplicationSet->valuesObject chain before helm
# sees them — §D2 live pair — and extended resources take positive integers
# only, so the ADD is the carrier). cf-160 C01 moved the GPU half: the gpu
# overlay's bare ADD retires by BLOCK DELETION (a null would be inert), so
# services/gpu renders claim-less AND names no amd.com/gpu pool in its
# llama-swap subtree. n2's falsifier probes that deletion rule: a planted
# positive ADD must redden the needle, by name.
if want n2; then
  [ -f "$SWAP_VALUES" ] || fail "n2: $SWAP_VALUES missing"
  [ -f "$VALS" ] || fail "n2: $VALS missing"
  [ -f "$GPU_VALS" ] || fail "n2: $GPU_VALS missing"
  # (a) the gpu-ai overlay ADD: APU limits pair + the explicit requests
  #     mirror (positive per-cluster ADDs only, D26 shape) — cf-160 AC5:
  #     gpu-ai's claim lines stay byte-identical to the cf-143 landing.
  grep -qE "^[[:space:]]*${APU_CLAIM}: 1" "$VALS" \
    || fail "n2: $VALS carries no live '${APU_CLAIM}: 1' overlay line — the APU claimant left the gpu-ai overlay (cf-160 moves radiance, not gpu-ai's APU lane — AC5)"
  if grep -qE "^[[:space:]]*amd\.com/gpu:[[:space:]]*null[[:space:]]*$" "$VALS"; then
    fail "n2 (C10): the inert 'amd.com/gpu: null' retirement line is still in the gpu-ai overlay — nulls never reach helm through the chain (§D2/D26); the carrier is the per-cluster ADD, delete the null"
  fi
  # (b) cf-160 C01: the gpu router is CLAIM-LESS — no bare ADD line survives,
  #     no ': null' stands in for its retirement, and the llama-swap subtree
  #     claims no amd.com/gpu pool at all (radiance claims arrive in C02
  #     under the top-level radiance* subtrees, never inside llama-swap).
  gpu_claimless_needles() {  # $1 = services/gpu values path (real or planted)
    local f="$1"
    if grep -qE "^[[:space:]]*amd\.com/gpu:[[:space:]]*[0-9]+[[:space:]]*$" "$f"; then
      printf 'GPU-BARE-ADD: a live bare "amd.com/gpu: <n>" ADD remains in %s — cf-160 C01 retires the gpu router claim by DELETING the overlay block (nulls are inert through the chain, D26)\n' "$f"
      return 1
    fi
    if grep -qE "^[[:space:]]*amd\.com/gpu[a-z0-9-]*:[[:space:]]*null[[:space:]]*$" "$f"; then
      printf 'GPU-NULL-RETIRE: a ": null" claim retirement sits in %s — deletion, not a null, is the only retirement carrier (§D2/D26)\n' "$f"
      return 1
    fi
    python3 - "$f" <<'PY'
import re, sys, yaml
doc = yaml.safe_load(open(sys.argv[1])) or {}
bad = []
def walk(node, keys):
    if isinstance(node, dict):
        for k, v in node.items():
            if re.fullmatch(r"amd\.com/gpu[a-z0-9-]*", str(k)) and str(v).isdigit():
                bad.append(keys + [str(k)])
            walk(v, keys + [str(k)])
    elif isinstance(node, list):
        for i, v in enumerate(node):
            walk(v, keys + [f"[{i}]"])
walk(doc.get("llama-swap") or {}, ["llama-swap"])
if bad:
    print("GPU-CLAIM-IN-LLAMA-SWAP: the gpu llama-swap subtree still claims GPU pools at "
          + "; ".join(".".join(b) for b in bad)
          + " — the router pod ships claim-less (DECISIONS 2026-11-28: gpu-r9700 starves the fn TP2 lane, gpu-8060S unverified in the guest)")
    sys.exit(1)
PY
    [ $? -eq 0 ] || return 1
    return 0
  }
  gpu_claimless_needles "$GPU_VALS" \
    || fail "n2 (cf-160 C01 AC2): the gpu cluster is not claim-less (reason above) — a leftover ADD Pending-strands the public router on the pool layout the flip just created"
  # (c) C10: the chart default is CLAIM-LESS (pools named only per-cluster);
  # no claim of ANY name lives in the chart anymore.
  if grep -E "^[[:space:]]*amd\.com/gpu(-[a-z0-9-]+)?:[[:space:]]*[0-9]+[[:space:]]*$" "$SWAP_VALUES" | grep -vqE '^[[:space:]]*#'; then
    fail "n2 (C10): a LIVE GPU-claim line remains in charts/llama-swap/values.yaml — the carrier moved per-cluster (D26); a tree-global claim is exactly what cannot be retired through the chain"
  fi
  # the fallback comment retired as realized prose (needle mirror of the pytest leg)
  if grep -qi "fallback once a naming-capable plugin exists" "$SWAP_VALUES"; then
    fail "n2: the 'fallback once a naming-capable plugin exists' comment survived — it rewrites to per-cluster REALIZED prose (C07 task, D21 wording)"
  fi
  # Falsifier (cf-160 C01 Tests bullet 2, the roster suite's T4 law mirrored):
  # a tree where the ADD survived must redden gpu_claimless_needles BY NAME —
  # an unprobed needle is an always-pass with extra syntax.
  probe2=$(mktemp -d)
  { cat "$GPU_VALS"; printf 'cf160probe:\n  resources:\n    limits:\n      %s: 1\n' "$BARE_CLAIM"; } > "$probe2/planted.yaml"
  if gpu_claimless_needles "$probe2/planted.yaml" >/dev/null 2>&1; then
    rm -rf "$probe2"
    fail "n2 (cf-160 teeth): a planted bare 'amd.com/gpu: 1' ADD passed the claim-less needle — the AC2 guard has become an always-pass"
  fi
  diag2=$(gpu_claimless_needles "$probe2/planted.yaml" 2>&1 | head -1 || true)
  printf '%s' "$diag2" | grep -q 'GPU-BARE-ADD' \
    || { rm -rf "$probe2"; fail "n2 (cf-160 teeth): the planted ADD reddened without the named GPU-BARE-ADD reason: $diag2"; }
  rm -rf "$probe2"
  if [ -n "${AMD_GPU_FLIP_COMMIT:-}" ]; then
    # Same-wave guard (review-time), accepted wave shapes:
    #   WAVE-A (C07/C08 landings): the chart conversion + the radiance values
    #     legs + the gpu-ai service file — one commit (R6-Q4-2);
    #   WAVE-B (C09 live-defect fix): the values key + the runbook doc;
    #   WAVE-C (cf-160 C01 REWRITE of the C10 carrier direction): services/gpu
    #     flips to the internal entry + claim-less overlay IN THE SAME COMMIT
    #     as this suite's law amendment. Transfer checks inverted with the
    #     move: services/gpu bare line 1->0 and the rocm repository line ->
    #     git-path; the chart and the gpu-ai claim lines hold zero-diff (C01
    #     touches neither — AC5);
    #   NON-FLIP (C11 AC4.4 / C15 census law): claim-neutral commits, the
    #     sorted claim-line multiset per touched file as the discriminator.
    stat=$(git show --stat --format= "$AMD_GPU_FLIP_COMMIT" 2>/dev/null || true)
    [ -n "$stat" ] || fail "n2: AMD_GPU_FLIP_COMMIT=$AMD_GPU_FLIP_COMMIT is not a commit"
    wave_a() {
      for path in charts/amd-gpu/ charts/radiance/ "$VALS"; do
        printf '%s\n' "$stat" | grep -q "$path" || return 1
      done
    }
    wave_b() {
      for path in charts/amd-gpu/ .agents/notes/radiance-on-target-acceptance.md; do
        printf '%s\n' "$stat" | grep -q "$path" || return 1
      done
    }
    wave_c() {
      # cf-160 baseline-split (coord DECISIONS 2026-11-28, validation round):
      # this suite's law amendment rode the BASELINE commit (2451e89cb), so the
      # flip commit carries the carrier files, not the suite. WAVE-C = the gpu
      # service file in the flip commit AND the law already in force — either
      # in THIS commit (classic lockstep) or in its parent tree (baseline
      # carrier: git grep the amendment marker at the parent). Same target
      # state, split commit shape — no functional widening: a flip commit
      # touching neither the suite nor a law-carrying parent still fails.
      printf '%s\n' "$stat" | grep -q "$GPU_VALS" || return 1
      if printf '%s\n' "$stat" | grep -q tests/services/amd-gpu-naming.sh; then
        return 0
      fi
      git show "$AMD_GPU_FLIP_COMMIT^:tests/services/amd-gpu-naming.sh" 2>/dev/null \
        | grep -q "cf-160 C01 amendment"
    }
    non_flip() {
      local f b a
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        b=$(git show "$AMD_GPU_FLIP_COMMIT^:$f" 2>/dev/null | grep -oE '^[[:space:]]*["'\'']?amd\.com/gpu[-a-z0-9]*["'\'']?:[[:space:]]*["'\'']?[0-9]+' | sort || true)
        a=$(git show "$AMD_GPU_FLIP_COMMIT:$f" 2>/dev/null | grep -oE '^[[:space:]]*["'\'']?amd\.com/gpu[-a-z0-9]*["'\'']?:[[:space:]]*["'\'']?[0-9]+' | sort || true)
        [ "$b" = "$a" ] || return 1
      done < <(git show --name-only --format= "$AMD_GPU_FLIP_COMMIT" | sed '/^$/d')
      return 0
    }
    if wave_c; then
      shape="WAVE-C (cf-160 naming-flip wave: services/gpu carrier + the law already in force — same commit or, per the coord baseline-split ruling, carried by its parent 2451e89cb)"
    elif wave_a; then
      shape="WAVE-A (conversion wave)"
    elif wave_b; then
      shape="WAVE-B (C09 defect-fix wave: values + runbook)"
    elif non_flip; then
      shape="NON-FLIP (claim census UNCHANGED — sorted claim-line multiset per touched file, carrier files included: a claim-neutral wave is neutral wherever it touches — the C15 repair; any claim-moving commit still needs a real wave shape, D27 census law)"
    else
      fail "n2: same-wave violation — commit $AMD_GPU_FLIP_COMMIT matches NO accepted shape (WAVE-C: $GPU_VALS with the cf-160 law already in force at this commit or its parent — the baseline-split model, coord DECISIONS 2026-11-28; WAVE-A: charts/amd-gpu + charts/radiance + $VALS; WAVE-B: charts/amd-gpu + runbook) — a flip commit with no law behind it leaves the tree on a stale carrier law between syncs"
    fi
    claim_note=""
    if printf '%s\n' "$stat" | grep -q "$GPU_VALS"; then
      gpu_now=$(git show "$AMD_GPU_FLIP_COMMIT:$GPU_VALS" 2>/dev/null | grep -cE '^[[:space:]]*amd\.com/gpu:[[:space:]]*[0-9]+[[:space:]]*$' || true)
      gpu_before=$(git show "$AMD_GPU_FLIP_COMMIT^:$GPU_VALS" 2>/dev/null | grep -cE '^[[:space:]]*amd\.com/gpu:[[:space:]]*[0-9]+[[:space:]]*$' || true)
      repo_now=$(git show "$AMD_GPU_FLIP_COMMIT:$GPU_VALS" 2>/dev/null | grep -c 'rocm\.github\.io' || true)
      repo_before=$(git show "$AMD_GPU_FLIP_COMMIT^:$GPU_VALS" 2>/dev/null | grep -c 'rocm\.github\.io' || true)
      if [ "$shape" != "${shape#WAVE-C}" ]; then
        # TRANSFER check, cf-160 direction: the gpu bare claim DIES here and
        # the external chart source becomes the git path — one live bare line
        # before, zero after; the rocm repository line the same.
        [ "$gpu_before" -ge 1 ] || fail "n2 transfer check (cf-160): $AMD_GPU_FLIP_COMMIT is NOT the naming-flip wave (its parent already carries zero gpu bare claims) — point the env at the flip commit (fd88904ef), not at a later $GPU_VALS-touching chunk commit"
        [ "$gpu_now" = "0" ] || fail "n2 transfer check (cf-160): the flip commit left $gpu_now gpu bare ADD line(s) — the claim-less router means ZERO (block deletion, not null)"
        [ "$repo_before" -ge 1 ] || fail "n2 transfer check (cf-160): the parent had no rocm.github.io line to convert — the external entry was already gone before this wave?"
        [ "$repo_now" = "0" ] || fail "n2 transfer check (cf-160): services/gpu still names rocm.github.io ($repo_now line(s)) — entry repository->git-path is the flip's other half"
        claim_note=" + cf-160 transfer verified (gpu bare $gpu_before->0, repository $repo_before->0)"
      else
        [ "$gpu_now" = "$gpu_before" ] \
          || fail "n2: the $shape commit moved the gpu-overlay bare claims ($gpu_before -> $gpu_now) — only WAVE-C may do that"
      fi
    fi
    if printf '%s\n' "$stat" | grep -q "$VALS" && [ "$shape" != "${shape#WAVE-C}" ]; then
      ai_now=$(git show "$AMD_GPU_FLIP_COMMIT:$VALS" 2>/dev/null | grep -oE '^[[:space:]]*amd\.com/gpu[a-z0-9-]*:[[:space:]]*["'\'']?[0-9]+' | sort || true)
      ai_before=$(git show "$AMD_GPU_FLIP_COMMIT^:$VALS" 2>/dev/null | grep -oE '^[[:space:]]*amd\.com/gpu[a-z0-9-]*:[[:space:]]*["'\'']?[0-9]+' | sort || true)
      # cf-160 C01 AC5: gpu-ai's claim lines are byte-identical across the
      # flip commit (the C15 census law applied to the untouched twin).
      # C02/C04 move gpu-ai lines in THEIR waves, with THEIR guards.
      [ "$ai_now" = "$ai_before" ] \
        || fail "n2 (cf-160 AC5): the naming-flip commit touched gpu-ai claim lines ($ai_before -> $ai_now) — C01 leaves services/gpu-ai byte-identical (its APU ADD and internal entry stay)"
      claim_note="$claim_note + gpu-ai claim multiset unchanged"
    fi
    ok "n2: carrier needles green (gpu claim-less + gpu-ai ADD intact + chart claim-less), the planted-ADD falsifier reddened by name, AND the $shape same-wave guard verified$claim_note against $AMD_GPU_FLIP_COMMIT"
  else
    skip "n2: same-wave COMMIT guard not run — review sets AMD_GPU_FLIP_COMMIT=<sha> and re-runs n2 (git-show check incl. the cf-160 transfer + gpu-ai multiset legs, C01 Tests bullet 3)"
    ok "n2: carrier law holds — gpu-ai overlay ADDs gpu-8060s with NO inert null line, services/gpu renders CLAIM-LESS (bare ADD gone, no null substitute, no amd.com/gpu key anywhere in its llama-swap subtree — falsifier-proven), the chart ships NO GPU claim at all (claim-less default, D26), fallback comment retired (same-wave commit guard deferred to review)"
  fi
fi

# --- n3: per-cluster claim sweep (AC4 re-scoped) --------------------------------
if want n3; then
  # Live requests/limits claim lines across charts/ services/, comments and
  # test fixtures excluded (the fixtures are RENDERS guarded by the
  # off-parity byte cadence — re-baselined at C10 by exactly the transferred
  # 2 lines, PROVENANCE era entry). cf-160 C01/C02/C04 law (both clusters run
  # the product-naming plugin):
  #   bare amd.com/gpu     -> claimed NOWHERE (the gpu overlay ADD retired by
  #                           deletion in C01; the chart has been claim-less
  #                           since C10; the name only ever advertises, never
  #                           claims);
  #   amd.com/gpu-8060s    -> ONLY services/gpu-ai/prod/values.yaml (overlay
  #                           flip; the APU claimant stays — cf-160 AC5) —
  #                           ledger/name mentions are comments, exempt;
  #   renamed pool ($R9700_CLAIM) -> charts/radiance defaults + BOTH service
  #                           files' radiance lanes (and, until C04 lands,
  #                           the gpu-ai strata controller — an admitted home
  #                           that goes empty, never a forbidden one). The
  #                           lane claims moved gpu-ai->gpu with the fleet in
  #                           C02; no other file carries the name claim-shaped.
  claim_grep() {  # $1=resource name -> "file:line: text" hits, non-comment, yaml-ish
    # The value class is QUOTED-OR-BARE. The bare-only pattern was VACUOUS on the
    # shipped tree: radiance/q27 author their claim pairs as strings (`: "2"`), so
    # the sweep saw zero live lines and every stray-guard underneath it passed by
    # silence (C01 AC3 — plan-session probe).
    grep -rn --include='*.yaml' --include='*.yml' --include='*.tpl' \
      -E "^[[:space:]]*$(printf '%s' "$1" | sed 's/\./\\./g'):[[:space:]]*[\"']?[0-9]+[\"']?[[:space:]]*$" \
      charts/ services/ 2>/dev/null \
      | grep -vE ':[0-9]+:[[:space:]]*#' \
      | grep -vE '^charts/[^/]+/tests/|^services/[^/]+/tests/' || true
  }
  retired_hits() {  # $1=root -> files under AC4's scopes naming the RETIRED pool whole
    local scope
    for scope in "${AC4_SCOPES[@]}"; do
      [ -d "$1/$scope" ] || continue
      grep -rl --binary-files=without-match -- "$RETIRED_R9700_CLAIM" "$1/$scope" 2>/dev/null \
        | sed "s|^$1/||" \
        | grep -vE '__pycache__|\.(tgz|pyc|png|ico)$' || true
    done
  }
  # cf-160: the bare CLAIM has no sanctioned home at all (the chart has been
  # claim-less since C10; the gpu overlay ADD retired by deletion in C01; the
  # gpu-ai node keeps the name at capacity 0). A live bare line ANYWHERE is
  # the Pending-forever defect. The sweep's own sharpness moves to the
  # falsifier below (a planted line must be seen) — the shipped tree matching
  # empty is now the GREEN state, not evidence of a vacuous grep.
  bad=$(claim_grep "$BARE_CLAIM" || true)
  if [ -n "$bad" ]; then
    fail "n3 (cf-160 AC2): bare amd.com/gpu live claim line(s) survive — the gpu router is claim-less and no pod may ask the retired shape:
$bad"
  fi
  if claim_grep "$BARE_CLAIM" | grep -q "^$GPU_VALS:"; then
    fail "n3 (cf-160): services/gpu carries a bare claim — the overlay ADD deletion did not land (the router would demand a pool the gpu node may not even hold)"
  fi
  bad=$(claim_grep "amd.com/gpu-8060s" | grep -vE '^services/gpu-ai/prod/values\.yaml:' || true)
  if [ -n "$bad" ]; then
    fail "n3 (stray-guard): live APU-name claims outside the gpu-ai overlay — the name exists only on the gpu-ai node, and cf-160 leaves the gpu-ai APU lane exactly as cf-143 landed it:
$bad"
  fi
  # Sanctioned R9700 claim homes (cf-160): charts/radiance (the chart-level
  # mentions, comments — the shell ships no resources map) AND BOTH service
  # files — the lane claims transfer services/gpu-ai -> services/gpu across
  # C02/C04, and the admission stays honest on both sides of the move. The
  # structural python legs below keep it truthful: a claim must sit INSIDE a
  # radiance lane's (or, until C04 retires it, the gpu-ai strata controller's)
  # container resources, not anywhere in an admitted file.
  bad=$(claim_grep "$R9700_CLAIM" | grep -vE '^charts/radiance/|^services/gpu/prod/values\.yaml:|^services/gpu-ai/prod/values\.yaml:' || true)
  if [ -n "$bad" ]; then
    fail "n3 (AC4): live claims of the renamed pool outside the sanctioned homes (charts/radiance + the two service files' admitted controllers) —
$bad"
  fi
  for svc_file in "$VALS" "$GPU_VALS"; do
    python3 - "$svc_file" "$R9700_CLAIM" <<'PY' || fail "n3: a service-file R9700 claim sits outside an admitted lane's container resources (see diagnostics; file: $svc_file)"
import sys, yaml
path, claim = sys.argv[1], sys.argv[2]
doc = yaml.safe_load(open(path)) or {}
def admitted(keys):
    # keys = path down to the requests/limits map (claim key not included —
    # the diagnostic identity the same-wave python twin also walks).
    # D30 twin-drift law: this predicate is the bash twin of the python stray
    # guard in charts/llama-swap/tests/test_cf143_naming_flip.py — move HERE and
    # there together, never one alone. cf-160: this now runs against BOTH
    # service files (the lane claims transfer gpu-ai -> gpu with the fleet).
    lane = keys[0] if keys else ""
    shape = len(keys) >= 6 and keys[1:3] == ["app-template", "controllers"] \
        and keys[-1] in ("requests", "limits") and keys[-2] == "resources"
    radiance = str(lane).startswith("radiance")
    # C04/D17 strata claimant, SUPERSEDED-FOR-GPU-AI by cf-160 C04 (the claim
    # pair retires; the admission stays for the pre-C04 waves and any cluster
    # that legitimately re-hosts a strata lane — the shape law is what bites).
    strata = lane == "llama-swap" and keys[3:6] == ["strata", "containers", "strata"]
    return shape and (radiance or strata)
def law_errs(doc):
    found = []
    def walk(node, keys):
        if isinstance(node, dict):
            for k, v in node.items():
                if str(k) == claim:
                    if not admitted(keys):
                        found.append(f"{keys + [str(k)]} -> {v!r} (want a radiance* release or the llama-swap strata controller, .../containers/<name>/resources/{{requests,limits}})")
                    else:
                        lane = keys[0] if keys else ""
                        if lane == "llama-swap" and str(v) != "1":
                            found.append(f"{keys + [str(k)]} -> {v!r}: D17 rules strata's claim at count 1 in BOTH maps")
                        elif lane != "llama-swap" and not isinstance(v, str):
                            found.append(f"{keys + [str(k)]} -> {v!r}: radiance lanes ship the QUOTED string form — the C01 AC3 sharpness law, moved here from the bash sweep (which cannot see structure): an int claim in a radiance block is drift, not a form the sweep sanctions")
                walk(v, keys + [str(k)])
        elif isinstance(node, list):
            for i, v in enumerate(node):
                walk(v, keys + [f"[{i}]"])
    walk(doc, [])
    return found
errs = law_errs(doc)
# Teeth of the admission+form law itself (the always-pass class): plant claims on
# admitted homes (must stay quiet) and on UNadmitted/unformed shapes (must each
# error). An allow-list nobody probes is a blanket carve with extra syntax.
def plant(keys, val="1"):
    d, cur = {}, None
    for k in keys[:-1]:
        nxt = {}
        if cur is None:
            d = cur = {k: nxt}
        else:
            cur[k] = nxt
        cur = nxt
    cur[keys[-1]] = val
    return d
L = ["app-template", "controllers"]
C = ["containers"]
RAD = ("radiance", *L, "radiance", *C, "radiance", "resources")
STR = ("llama-swap", *L, "strata", *C, "strata", "resources")
teeth = [
    ((*RAD, "requests"), "1", False),
    ((*RAD, "limits"), "2", False),
    # int 1 on strata is the C07/C10 APU-claim idiom D17 cites as the shape
    # precedent (amd.com/gpu-8060s: 1 at services/gpu-ai/prod/values.yaml:205) —
    # admitted, not a form drift.
    ((*STR, "requests"), 1, False),
    ((*STR, "limits"), "1", False),
    ((*RAD, "requests"), 1, True),
    ((*STR, "limits"), "2", True),
    (("llama-swap", *L, "llama-swap", *C, "llama-swap", "resources", "requests"), "1", True),
    (("gpu", *L, "strata", *C, "strata", "resources", "requests"), "1", True),
    ((*STR[:-1], "claims"), "1", True),
]
for keys, val, want_err in teeth:
    got = bool(law_errs(plant(list(keys) + [claim], val)))
    if got != want_err:
        errs.append(f"TEETH: planted {val!r} at {keys} {'passed the law' if not got else 'was rejected'} — want {'rejection' if want_err else 'admission'}; the admission+form law is losing its teeth")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  done
  bare_gpu=$(claim_grep "$BARE_CLAIM" | grep -c "^$GPU_VALS:" || true)
  [ "$bare_gpu" = "0" ] \
    || fail "n3 (cf-160 C01 AC2): services/gpu carries $bare_gpu bare-claim line(s) — the router is claim-less; the overlay ADD was retired by deletion"
  if claim_grep "$APU_CLAIM" | grep -q "^$GPU_VALS:"; then
    fail "n3: the gpu overlay claims ${APU_CLAIM} — the gpu-ai node owns that name; the gpu guest's iGPU presence is unverified (DECISIONS 2026-11-28: a claim on a pool that may not exist strands the public router Pending)"
  fi
  # --- C01 AC1 zero-stale, bash twin of the python AC4 leg. Absolute, not cosmetic:
  # R-Q5 — after the roll the retired name advertises capacity 0 PERMANENTLY, so one
  # surviving claim line is a pod that PENDINGs forever with no fallback under it
  # (bare amd.com/gpu sits at 0 as well).
  stale=$(retired_hits . | sort -u || true)
  if [ -n "$stale" ]; then
    fail "n3 (C01 AC1 zero-stale): $(printf '%s\n' "$stale" | wc -l) file(s) in the AC4 scopes (${AC4_SCOPES[*]}) still name the retired pool — the rename is ONE atomic wave; history belongs in the plan folder and in git, both outside these scopes:
$(printf '%s\n' "$stale" | head -24)"
  fi
  # --- Teeth: the live name is a PREFIX of the retired one, which is exactly where a
  # false-green hides, so the probe tree carries both spellings and the scan must
  # flag only the straggler.
  probe=$(mktemp -d)
  mkdir -p "$probe/charts/x" "$probe/tests/y"
  printf 'claims:\n  %s: "1"\n' "$R9700_CLAIM" > "$probe/charts/x/live.yaml"
  printf 'claims:\n  %s: "1"\n' "$RETIRED_R9700_CLAIM" > "$probe/charts/x/straggler.yaml"
  printf 'the old pool %s stayed in this note\n' "$RETIRED_R9700_CLAIM" > "$probe/tests/y/note.md"
  hits=$(retired_hits "$probe" | sort -u || true)
  [ -n "$hits" ] || { rm -rf "$probe"; fail "n3 (C01 teeth): a planted straggler tree read as clean — the assembled constant or the scope list has become an always-pass"; }
  printf '%s\n' "$hits" | grep -q 'straggler.yaml' \
    || { rm -rf "$probe"; fail "n3 (C01 teeth): the planted claim straggler was not flagged:\n$hits"; }
  printf '%s\n' "$hits" | grep -q 'live.yaml' \
    && { rm -rf "$probe"; fail "n3 (C01 teeth): the scan flagged the LIVE claim file — a needle that matches the live name cannot tell a clean tree from a straggler tree"; }
  # Placement teeth (C03 Tests, re-aimed by cf-160): services/gpu BECAME an
  # admitted home (the lanes moved there in C02), so the planted stray now
  # lands in services/media — a cluster that owns neither R9700 pool nor
  # radiance lane. The sweep must still call it out; an allow-list nobody
  # probes is a blanket carve with extra syntax.
  mkdir -p "$probe/services/media/prod"
  printf 'resources:\n  limits:\n    %s: "1"\n' "$R9700_CLAIM" > "$probe/services/media/prod/values.yaml"
  stray=$(cd "$probe" && claim_grep "$R9700_CLAIM" | grep -vE '^charts/radiance/|^services/gpu/prod/values\.yaml:|^services/gpu-ai/prod/values\.yaml:' || true)
  printf '%s\n' "$stray" | grep -q 'services/media/prod/values.yaml' \
    || { rm -rf "$probe"; fail "n3 (cf-160 placement teeth): a claim planted in services/media/ (a cluster whose plugin advertises no such pool) passed the carrier law — the allow-list has become an always-pass:\n$stray"; }
  # The bare-name falsifier (cf-160 AC2 sharpness): the sweep must SEE a
  # planted bare ADD — the shipped tree matching empty is now the GREEN state,
  # so without this arm "no bare claims" could hide an inert pattern.
  printf 'resources:\n  limits:\n    %s: 1\n' "$BARE_CLAIM" > "$probe/services/media/prod/bare.yaml"
  seen=$(cd "$probe" && claim_grep "$BARE_CLAIM" || true)
  printf '%s\n' "$seen" | grep -q 'bare.yaml' \
    || { rm -rf "$probe"; fail "n3 (cf-160 bare teeth): a planted bare 'amd.com/gpu: 1' ADD was invisible to claim_grep — the bare-emptiness arm above is silence, not law"; }
  rm -rf "$probe"
  # --- C01 AC3 sharpness: the sweep must actually SEE the shipped claim lines. A
  # stray-guard that matches nothing is indistinguishable from a clean tree, and the
  # quoted claim pairs are exactly what the old bare-value pattern hid.
  shipped=$(claim_grep "$R9700_CLAIM" || true)
  [ -n "$shipped" ] \
    || fail "n3 (C01 AC3 sharpness): the R9700 sweep matches NO live claim line in charts/ or services/ — the lanes ship their pairs as QUOTED strings ($R9700_CLAIM: \"2\") in the service files, so a sweep that misses them turns every stray-guard in this block vacuous"
  # The per-line FORM check this arm used to run ("every shipped claim QUOTED")
  # was a shape assumption that died with C04/D17: the strata claim rides the
  # C07/C10 APU idiom, an unquoted int (amd.com/gpu-8060s: 1 is the precedent
  # D17 cites verbatim). A grep cannot tell "unquoted strata idiom" from
  # "unquoted drift inside a radiance block", so the form law moved UP into the
  # structural python leg above (radiance ⇒ quoted string, strata ⇒ count 1,
  # either type), teeth-probed there. Dropping the blanket check does not drop
  # the sharpness: the non-empty arm above still pins that the sweep SEES the
  # quoted pair, and every shipped line is structurally adjudicated below.
  ok "n3: carrier-law sweep clean AND SHARP — quoted and bare claim values both matched (the shipped pair form is SEEN, not skipped), NO bare claim anywhere (falsifier-proven), the APU name ONLY in the gpu-ai overlay, the R9700 pool ONLY in charts/radiance + the two service files' admitted controllers, the retired tier absent from all four AC4 scopes, and the planted-straggler/planted-placement/planted-bare probes prove all three sweeps fire (cf-160 C01 AC1-AC3 on top of the C10/D26 carrier law)"
fi

# --- n4: the vendored chart's expected-names ledger (the C02 authority) ---------
if want n4; then
  [ -f "$VENDORED" ] || fail "n4: $VENDORED missing — the amd-gpu chart (first-party since C08/D23) is the producer of the pool names; the ledger comment lives here"
  grep -qF "$R9700_CLAIM" "$VENDORED" || fail "n4: $VENDORED never names ${R9700_CLAIM} (the 7551/C0 pool the D24 patched table derives; C02 claims it)"
  grep -qF "$APU_CLAIM" "$VENDORED" || fail "n4: $VENDORED never names ${APU_CLAIM} (the 1586 product pool llama-swap flips to)"
  grep -E "^[[:space:]]*#" "$VENDORED" | grep "7551" | grep -qF "${R9700_CLAIM#amd.com/}" \
    || fail "n4: no ledger COMMENT row mapping 7551 (R9700) to ${R9700_CLAIM#amd.com/} — the patched-table name (D24) must sit where the test reads it (same-line row form)"
  grep -E "^[[:space:]]*#" "$VENDORED" | grep "1586" | grep -q "gpu-8060s" \
    || fail "n4: no ledger COMMENT row mapping 1586 (APU) to gpu-8060s"
  # cf-161 C04 (Q5 compute-and-go): the third patched-table row grows a ledger
  # row in the SAME grammar — designed-red until the C04 values wave lands the
  # 7448 row and this comment together (the radiance identity leg reads the
  # same authority for the W7900 pairing).
  grep -E "^[[:space:]]*#" "$VENDORED" | grep "7448" | grep -qF "${W7900_CLAIM#amd.com/}" \
    || fail "n4: no ledger COMMENT row mapping 7448 (W7900) to ${W7900_CLAIM#amd.com/} — the cf-161 C04 patched-table pool must sit where the tests read it (same-line row form)"
  # The fallback trap named (its decision tree stays in the runbook, C06):
  grep -qi "fallback" "$VENDORED" \
    || fail "n4: the unknown-(device,revision) -> bare amd.com/gpu fallback trap is not named beside the ledger"
  ok "n4: the chart's values ledger records 7551/C0->${R9700_CLAIM#amd.com/} (patched table), 1586->${APU_CLAIM#amd.com/} (carried rows), 7448/00->${W7900_CLAIM#amd.com/} (cf-161 C04 third card) and the fallback trap + WATCH (cross-chart join: charts/radiance/tests/test_resource_name_identity.py)"
fi

# --- n5: the render-CI deliverable (file scope: .github_old/workflows/...) ---------
# The 2026-12-09 GitHub Actions retirement archived the whole .github tree to
# .github_old (git mv, contents byte-identical), so this deliverable is now a
# preserved record, not a live gate: GitHub only schedules from
# .github/workflows. The leg keeps pinning the file's exact bytes — the
# archived trigger paths still carry the flip-wave history.
if want n5; then
  [ -f "$WORKFLOW" ] || fail "n5: $WORKFLOW missing — the clone-of-idiom render CI is a C07 deliverable"
  python3 - "$WORKFLOW" <<'PY' || fail "n5: the amd-gpu workflow diverges from the clone idiom (triggers/ladder)"
import sys, yaml
wf = yaml.safe_load(open(sys.argv[1]))
on = wf.get("on") or wf.get(True) or {}
# cf-160 C01: services/gpu joins the paths (the gpu amd-gpu entry flipped
# internal, making this chart's rendering law reachable from that file).
# DESIGNED-RED until the C01 dev wave lands the workflow edit alongside.
want = {"charts/amd-gpu/**", "services/gpu-ai/prod/values.yaml",
        "services/gpu/prod/values.yaml", ".github/workflows/amd-gpu-render-tests.yaml"}
for kind in ("push", "pull_request"):
    paths = set((on.get(kind) or {}).get("paths") or [])
    assert paths == want, f"{kind} trigger paths {sorted(paths)} != {sorted(want)}"
runs = []
def walk(n):
    if isinstance(n, dict):
        if isinstance(n.get("run"), str):
            runs.append(n["run"])
        for v in n.values():
            walk(v)
    elif isinstance(n, list):
        for v in n:
            walk(v)
walk(wf)
joined = "\n".join(runs)
for step in ("helm lint charts/amd-gpu", "helm template", "charts/amd-gpu/tests"):
    assert step in joined, f"ladder missing {step!r}"
PY
  ok "n5: the archived amd-gpu-render-tests.yaml holds the flip-wave trigger paths and the lint + template + pytest ladder (plan Commands CI-shape; preserved record since the 2026-12-09 .github retirement)"
fi

printf 'PASS: amd-gpu naming-wave contract checks (%d ok)\n' "$checks"
