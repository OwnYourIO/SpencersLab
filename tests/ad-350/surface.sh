#!/usr/bin/env bash
# AD-350 radiance tp2 surface suite (agent-test, 2026-12-18).
#
# Pins C01 "## Tests" (FINDINGS.md deliverable contract: file + five section
# headers), C02 "## Tests" (pin-parity greps from the plan's Commands, the
# scoped no-diff guard, and the FINDINGS.md pending-bump provenance section)
# and C03 "## Tests" (the no-byte guard widened to custom-values/, plus the
# dated live-read receipt the C03 dev leg records) and C04 "## Tests" (t3
# RESHAPED by owner ruling: charts/ untouched AND the services/ diff is
# exactly the swift-tp2 image override hunk — additive-only, one file; plus
# the rendered-values leg: the swift-tp2 release renders 2.10.0 while
# flash-tp1 renders the chart base tag and never 2.10.0) — plus the plan
# Commands smoke leg (helm lint + template on charts/radiance). No unit-test
# suite exists for this ticket: the deliverables are evidence documents and
# dated records, so the contract pins are file/section/grep checks, and the
# scoped-diff guard is the load-bearing leg (only the ruling's one hunk may
# move; nothing else in charts/, services/ or custom-values/ may).
#
# AC trace: t1[C01 AC1 — FINDINGS.md exists] t2[C01 AC1/AC3 — the five
# section headers (slow-load, memory inventory, ngram pricing, KV-ceiling,
# Grafana) and the KV section's 2.10.1-floor arithmetic needle] t3[C01 guard +
# C02 AC2 — no committed diff AND no uncommitted/untracked byte under charts/
# or services/ vs the merge-base with main — C04 RESHAPE: charts/ +
# custom-values/ stay untouched and the services/ diff is exactly the
# additive swift-tp2 image-override hunk in one file] t4[C02 — pin-parity: the engine
# tag byte equals the merge-base byte (Renovate-owned; this run edits no
# byte — RELATIVE because PR #371 already moved origin/main to 2.10.1)] t5[C02 — env
# parity: the swift-tp2 40Gi/60Gi band pair and the MTP env census are
# unchanged] t6[C02 AC1 — FINDINGS.md carries a PENDING-BUMP provenance
# section with a sha256 digest pair and a recorded API-read date] t7[plan
# Commands — helm lint + helm template smoke] t8[C03 AC1 + plan Commands
# leg (2) — the dated live-read receipt file exists and carries the read
# timestamp, the re-resolved swift-tp2 pod name, the observed 2.10.0 image
# tag, the Deployment cross-read and the SATISFIED-or-NEEDS_INFO verdict —
# the agent performs the MCP live read, the script guards the recorded
# receipt]. t9[C04 AC1/AC2 — rendered-values: the swift-tp2 release render
# resolves docker.io/stilldeadcode/radiance:2.10.0 and the flash-tp1 render
# resolves the chart base tag (merge-base-relative) and never 2.10.0].
#
# Red posture: t1/t2/t6/t8 are DESIGNED RED until the chunk dev lands its
# deliverable (FINDINGS.md / the C03 receipt); t9 is DESIGNED RED until C04
# dev lands the override (the swift render resolves the base tag before it).
# t3/t4/t5/t7 are green at base and HOLD — t3 vacuously green until the
# override lands, then reddens on any byte outside the ruling's one hunk.
# The wording is dev's; these needles are the contract.
#
# Offline-deterministic text pins plus the plan Commands smoke; no server.
#
# Usage:
#   bash tests/ad-350/surface.sh            # t1..t9
#   bash tests/ad-350/surface.sh t3 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

TF=".agents/plans/2026/2026-12-chore-radiance-tp2-containers"
FINDINGS="$TF/FINDINGS.md"
CHART_VALUES="charts/radiance/values.yaml"
SVC_VALUES="services/gpu/prod/values.yaml"
RECEIPT="tests/ad-350/c03-live-read.receipt"

export PATH="$HOME/.local/bin:$PATH"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

WANT=("$@")
wants() { # wants <name>: run this check when no subset was named or it is listed
  [ ${#WANT[@]} -eq 0 ] && return 0
  local w
  for w in "${WANT[@]}"; do [ "$w" = "$1" ] && return 0; done
  return 1
}

if [ ${#WANT[@]} -gt 0 ]; then
  for w in "${WANT[@]}"; do
    case "$w" in t1|t2|t3|t4|t5|t6|t7|t8|t9) ;; *) echo "unknown check: $w" >&2; exit 2 ;; esac
  done
fi

TMP=$(mktemp -d /tmp/opencode/ad350-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT

# lane_subtree <key>: the top-level lane subtree body of $SVC_VALUES with its
# 2-space indent stripped, so the chart's root-level keys (app-template: …)
# align for `helm template -f`. Extraction is by top-level key boundaries
# (column-0 lines end the subtree) — never by line numbers, which C04's
# insertion moves.
lane_subtree() {
  awk -v key="$1:" '
    $0 == key { found=1; next }
    found && /^[^ ]/ { exit }
    found { sub(/^  /, ""); print }
  ' "$SVC_VALUES"
}

# engine_tag <file>: the radiance engine's tag line (the repository line and
# its tag — the fetch-init image's tag is a different key and stays out).
engine_tag() { grep -A2 'repository: docker.io/stilldeadcode/radiance' "$1" | grep -oE 'tag: "[^"]+"' | head -1; }

# --- t1 [C01 AC1] the deliverable exists -----------------------------------
if wants t1; then
  if [ -f "$FINDINGS" ]; then
    ok "t1: FINDINGS.md exists in the ticket folder"
  else
    fail "t1: $FINDINGS missing — C01 dev must write the findings document"
  fi
fi

# --- t2 [C01 AC1/AC3] five section headers + KV arithmetic needle ----------
if wants t2; then
  [ -f "$FINDINGS" ] || fail "t2: FINDINGS.md missing (C01 AC1) — cannot check sections"
  # One markdown header per ask; case-insensitive, any heading level.
  grep -qiE '^#+ .*(slow|load)'   "$FINDINGS" || fail "t2: no slow-load section header (C01 AC1)"
  grep -qiE '^#+ .*memory'        "$FINDINGS" || fail "t2: no memory-inventory section header (C01 AC1)"
  grep -qiE '^#+ .*ngram'         "$FINDINGS" || fail "t2: no ngram-pricing section header (C01 AC1)"
  grep -qiE '^#+ .*(kv|ceiling)'  "$FINDINGS" || fail "t2: no KV-ceiling section header (C01 AC1)"
  grep -qiE '^#+ .*grafana'       "$FINDINGS" || fail "t2: no Grafana-evidence section header (C01 AC1)"
  # C01 AC3: the KV answer prices against the 2.10.1 ring floor — the number
  # dev must show the arithmetic with (RESEARCH §5: 32768 -> >=49152).
  grep -qE '49152|48K|48k' "$FINDINGS" || fail "t2: no 2.10.1 KV-floor figure (49152/48K) — C01 AC3 arithmetic missing"
  ok "t2: FINDINGS.md carries the five section headers + the KV-floor needle"
fi

# --- t3 [C01/C02 guard → C04 RESHAPE] scoped diff = exactly the override hunk
if wants t3; then
  BASE=$(git merge-base HEAD main 2>/dev/null || git merge-base HEAD origin/main)
  # C04 obsoletes the no-byte guard BY DESIGN (owner ruling Q5 option (a)):
  # charts/ and custom-values/ stay untouched, and the whole services/ diff
  # is exactly the swift-tp2 image-override hunk — additive-only (the hunk
  # adds the image block + its comment, deletes nothing), one file. An empty
  # services diff is vacuously compliant pre-landing; t9 is the leg that
  # reddens until the override actually lands.
  untouched=$(git diff --stat "$BASE" -- charts/ custom-values/)
  untracked=$(git status --porcelain -- charts/ custom-values/ | grep '^??' || true)
  svc_files=$(git diff --name-only "$BASE" -- services/ || true)
  svc_untracked=$(git status --porcelain -- services/ | grep '^??' || true)
  added=$(git diff "$BASE" -- services/ | grep '^+' | grep -v '^+++' || true)
  removed=$(git diff "$BASE" -- services/ | grep '^-' | grep -v '^---' || true)
  errs=""
  if [ -n "$untouched" ]; then errs="$errs charts/custom-values diff: $untouched"; fi
  if [ -n "$untracked" ]; then errs="$errs untracked under charts/custom-values: $untracked"; fi
  if [ -n "$svc_untracked" ]; then errs="$errs untracked under services: $svc_untracked"; fi
  other=$(printf '%s\n' "$svc_files" | grep -v '^services/gpu/prod/values\.yaml$' | grep -v '^$' || true)
  if [ -n "$other" ]; then errs="$errs services files outside the lane values: $other"; fi
  if [ -n "$removed" ]; then errs="$errs services diff deletes bytes: $(printf '%s\n' "$removed" | head -3)"; fi
  if [ -n "$svc_files$added$removed" ] && ! printf '%s\n' "$added" | grep -q 'tag: "2\.10\.0"'; then
    errs="$errs services diff lacks the swift-tp2 tag: \"2.10.0\" addition"
  fi
  if [ -z "$errs" ]; then
    ok "t3: charts/ + custom-values/ untouched; services/ diff is exactly the additive swift-tp2 override hunk"
  else
    fail "t3: scoped diff outside the ruling's one hunk —$errs"
  fi
fi

# --- t4 [C02] pin-parity: this run moves no engine tag byte ----------------
if wants t4; then
  BASE4=$(git merge-base HEAD main 2>/dev/null || git merge-base HEAD origin/main)
  head_tag=$(engine_tag "$CHART_VALUES")
  base_tag=$(git show "$BASE4:$CHART_VALUES" | engine_tag /dev/stdin)
  # Relative, not absolute: Renovate owns this byte and PR #371 already moved
  # origin/main to 2.10.1 after this branch was cut at 2.9.0 — the contract is
  # "HEAD equals the merge-base byte", which survives the repo-law rebase.
  if [ -n "$head_tag" ] && [ "$base_tag" = "$head_tag" ]; then
    ok "t4: pin-parity — engine tag byte $head_tag equals merge-base (Renovate-owned, unmoved by this run)"
  else
    fail "t4: engine tag byte moved vs merge-base (base=$base_tag head=$head_tag) — hand-bump law: only Renovate moves this byte"
  fi
fi

# --- t5 [C02] env-parity: swift-tp2 band + MTP census unchanged ------------
if wants t5; then
  # The swift-tp2 band pair as re-anchored at HEAD 2026-12-18 (EXPLORE §2:
  # requests 40Gi / limits 60Gi). Subtree extraction, not line numbers —
  # C04's override insertion moves everything below it, and the pair inside
  # the lane subtree is the contract.
  sub=$(lane_subtree radiance-swift-tp2)
  echo "$sub" | grep -q 'memory: "40Gi"' || fail "t5: swift-tp2 request band memory: \"40Gi\" gone from its subtree (OQ2: band held this run)"
  echo "$sub" | grep -q 'memory: "60Gi"' || fail "t5: swift-tp2 limit band memory: \"60Gi\" gone from its subtree (OQ2: band held this run)"
  # The plan Commands' env-parity census: MTP authored on both lanes and the
  # resting lanes — 11 mentions at base (2026-12-18). Re-anchor ONLY by a
  # fresh owner/coord ruling, never by this run's convenience.
  c=$(grep -c 'RADIANCE_NUM_SPECULATIVE_TOKENS' "$SVC_VALUES")
  if [ "$c" -eq 11 ]; then
    ok "t5: env-parity — swift-tp2 40Gi/60Gi band held, MTP census 11"
  else
    fail "t5: RADIANCE_NUM_SPECULATIVE_TOKENS census is $c, expected 11 at base (services/ must not move this run)"
  fi
fi

# --- t6 [C02 AC1] pending-bump provenance section in FINDINGS.md -----------
if wants t6; then
  [ -f "$FINDINGS" ] || fail "t6: FINDINGS.md missing (C02) — cannot check provenance"
  grep -qi 'PENDING-BUMP' "$FINDINGS" || fail "t6: no PENDING-BUMP provenance section (C02: the 2.10.1 digest pair must be marked as pending, not beside the live ledger)"
  # Fresh derivation, not a copy from EXPLORE (C02 AC1): the section carries
  # sha256 digest(s) and a dated API read within its following lines.
  sec=$(grep -A 40 -i 'PENDING-BUMP' "$FINDINGS" | head -60)
  echo "$sec" | grep -q 'sha256:' || fail "t6: PENDING-BUMP section carries no sha256 digest (C02 AC1: digest pair required)"
  echo "$sec" | grep -qE '2026-12-[0-3][0-9]' || fail "t6: PENDING-BUMP section records no dated API read (C02 AC1: fresh derivation, timestamp recorded)"
  ok "t6: FINDINGS.md provenance section present with digests + read date"
fi

# --- t7 [plan Commands] helm lint + template smoke -------------------------
if wants t7; then
  if ! command -v helm >/dev/null; then
    fail "t7: helm not on PATH (export PATH=\$HOME/.local/bin:\$PATH)"
  fi
  # The dep tgz is gitignored (charts/**/charts); build it when absent so the
  # smoke is deterministic on a fresh worktree.
  if [ ! -d charts/radiance/charts ]; then
    helm dependency build charts/radiance >/dev/null 2>&1 || fail "t7: helm dependency build charts/radiance failed"
  fi
  helm lint charts/radiance >/dev/null 2>&1 || fail "t7: helm lint charts/radiance failed"
  helm template radiance charts/radiance >/dev/null 2>&1 || fail "t7: helm template radiance charts/radiance failed"
  ok "t7: plan Commands smoke — helm lint + template pass"
fi

# --- t8 [C03 AC1 + plan Commands leg 2] dated live-read receipt ------------
if wants t8; then
  if [ ! -f "$RECEIPT" ]; then
    fail "t8: $RECEIPT missing — C03 dev performs the live MCP read (pods_list re-resolve + pods_get + Deployment cross-read) and records: read_at timestamp, pod name, observed image tag, deployment cross-read, verdict (SATISFIED or NEEDS_INFO)"
  fi
  grep -qE '20[0-9]{2}-[01][0-9]-[0-3][0-9]' "$RECEIPT" || fail "t8: receipt records no dated read (C03 AC1: timestamp present)"
  grep -q 'gpu-radiance-swift-tp2-' "$RECEIPT" || fail "t8: receipt names no swift-tp2 pod — pod names churn within hours, re-resolve via pods_list and record the fresh name"
  grep -q '2\.10\.0' "$RECEIPT" || fail "t8: receipt does not record the observed 2.10.0 image tag (the directive's target version)"
  grep -qi 'deployment' "$RECEIPT" || fail "t8: receipt lacks the Deployment spec cross-read (C03 task 1: authority is spec.template.spec.containers[].image)"
  grep -Eq 'SATISFIED|NEEDS_INFO' "$RECEIPT" || fail "t8: receipt carries no verdict (C03 AC1: SATISFIED or NEEDS_INFO)"
  ok "t8: C03 receipt present — dated read, pod, 2.10.0 tag, Deployment cross-read, verdict"
fi

# --- t9 [C04 AC1/AC2] rendered-values: override reaches swift-tp2 only ----
if wants t9; then
  if ! command -v helm >/dev/null; then
    fail "t9: helm not on PATH (export PATH=\$HOME/.local/bin:\$PATH)"
  fi
  if [ ! -d charts/radiance/charts ]; then
    helm dependency build charts/radiance >/dev/null 2>&1 || fail "t9: helm dependency build charts/radiance failed"
  fi
  # The chart's base tag is read, not assumed — merge-base-relative by
  # construction (2.9.0 at this worktree, 2.10.1 after the rebase).
  base_tag=$(engine_tag "$CHART_VALUES" | grep -oE '[0-9][^"]*')
  lane_subtree radiance-swift-tp2  > "$TMP/swift-tp2.yaml"
  lane_subtree radiance-flash-tp1  > "$TMP/flash-tp1.yaml"
  swift_img=$(helm template gpu-radiance-swift-tp2 charts/radiance -f "$TMP/swift-tp2.yaml" 2>/dev/null | grep -oE 'docker\.io/stilldeadcode/radiance:[^ "]+' | head -1)
  flash_img=$(helm template gpu-radiance-flash-tp1 charts/radiance -f "$TMP/flash-tp1.yaml" 2>/dev/null | grep -oE 'docker\.io/stilldeadcode/radiance:[^ "]+' | head -1)
  if [ "$swift_img" = "docker.io/stilldeadcode/radiance:2.10.0" ]; then
    ok "t9: swift-tp2 render resolves the override image 2.10.0"
  else
    fail "t9: swift-tp2 render resolved '${swift_img:-<nothing>}' — expected docker.io/stilldeadcode/radiance:2.10.0 (C04 AC1; red until the override lands)"
  fi
  if [ "$flash_img" = "docker.io/stilldeadcode/radiance:$base_tag" ]; then
    ok "t9: flash-tp1 render resolves the chart base tag $base_tag (never the override)"
  else
    fail "t9: flash-tp1 render resolved '${flash_img:-<nothing>}' — expected the chart base tag $base_tag, never 2.10.0 (C04 AC2)"
  fi
fi

printf '%d checks passed\n' "$checks"