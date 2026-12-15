# EXPLORE — cf-269 chore: radiance swift tp2 prefix-cache 16 → 32 GiB

Scout grounding for AD-269 (double `--prefix-cache-mib` on the `radiance-swift-tp2`
lane from 16384 MiB to 32768 MiB). All paths relative to the worktree root
`/home/coder/SpencersLab/.agents/worktrees/cf-269-chore-radiance-swift-prefix-cache-32g`.

## 0. Naming correction (matters for the plan's vocabulary)

The card says "llama-swap `--prefix-cache-mib`", but the swift tp2 server is NOT a
llama-swap model: it is the **radiance engine** (`docker.io/stilldeadcode/radiance`,
pinned 2.9.0) served by chart **`charts/radiance`**. `--prefix-cache-mib` is a
radiance engine flag; `skills/llama-swap/SKILL.md` has ZERO prefix-cache content
(grep: no matches), and `charts/llama-swap/` mentions swift only in router-peers
evidence files (`charts/llama-swap/tests/evidence/radiance-swift-tp2-peers-expected.yaml`,
`radiance-swift-peers-expected.yaml`) and the golden config — none of which pin the
tier. The planner should cite the radiance chart/FORM, not the llama-swap skill.

## 1. The single value pin (the edit surface)

**`services/gpu/prod/values.yaml:5730-5731`** — the `radiance-swift-tp2:` lane block
(block starts at :5589), env entry:

```yaml
# THE PARKING TIER, the family figure 16384: it lands inside the
# pod cgroup, so the pair below funds it.        <- :5728-5729 comment
- name: RADIANCE_PREFIX_CACHE_MIB
  value: "16384"                                  <- :5730-5731  <-- THE EDIT
```

Full lane inventory of `RADIANCE_PREFIX_CACHE_MIB` in the same file (awk-mapped to
top-level lane blocks): radiance :2156 `"16384"`, radiance-q27 :2694 `"16384"`,
radiance-q27-tp2 :3217 `"16384"`, radiance-q27-i4r :3409 `"16384"`, radiance-i4r
:3853 `"16384"`, radiance-long-context :4282 `"30720"` (the D38 park-tier raise —
the exact precedent shape for this card), radiance-q435 :4712 `"16384"`,
radiance-q435-tp2 :5246 `"16384"`, radiance-swift :5511 `"16384"` (TP1 sibling),
radiance-swift-tp2 :5731 `"16384"` (this card). **Only the swift-tp2 row moves**;
every other lane keeps 16384 (or 30720) by the family-figure ruling — do not
harmonize (the D38 note in `.agents/notes/radiance-multi-instance-roster.md:151`
explicitly records "do not harmonize" for exactly this class of move).

No `custom-values/` involvement: `custom-values/gpu/` has no prefix-cache match.

## 2. How the value flows to the running pod

`RADIANCE_PREFIX_CACHE_MIB` (services values env) → the chart's config FORM in
**`charts/radiance/values.yaml:295-296`**:

```sh
[ -n "${RADIANCE_PREFIX_CACHE_MIB:-}" ] && opts="$opts
    prefix-cache-mib: $RADIANCE_PREFIX_CACHE_MIB"
```

(absent-means-absent OPTIONAL class; the rendered `radiance.yaml` model entry gets
`prefix-cache-mib: <n>` which the engine maps to `--prefix-cache-mib`). One edit
surface: the env value at services values :5731. The FORM needs no change.

## 3. Test lane — the pair law re-pin is REQUIRED (the gotcha)

`charts/radiance/tests/radiance_testlib.py`:

- **`SWIFT_TP2_PREFIX_CACHE_MIB = "16384"`** (:1818, "the family figure") is
  currently **defined but UNUSED** — `swift_tp2_profile()` (:1853-1868) derives from
  `swift_profile()` and does NOT override `--prefix-cache-mib`, so the TP2 profile
  inherits `SWIFT_PREFIX_CACHE_MIB` (:1725, TP1's, keep at "16384") through
  `swift_profile()`'s entry (:1780). To raise TP2 alone, dev must ADD
  `"--prefix-cache-mib": SWIFT_TP2_PREFIX_CACHE_MIB` to the `swift_tp2_profile()`
  spread (:1865-1868) after bumping the :1818 constant to `"32768"`.
- **`FLASH_PAIR_LAW` swift row (:3620-3623)**: `(SWIFT_APP_NAME, SWIFT_TP2_APP_NAME)`
  declares `value_leaves {tp, max-num-seqs, num-speculative-tokens}`,
  `added_leaves {tp-wire}`, `authored: 5`. A TP2-only tier raise makes
  `--prefix-cache-mib` a MOVED leaf of the pair → the row must carry
  `"prefix-cache-mib"` in `value_leaves` and `authored: 6` (the leg computes
  `authored = len(moved)+len(added)+1` = 4+1+1). This is the exact D38 re-pin
  pattern: fn↔long-context went 6→7 the same way
  (`charts/radiance/tests/test_tp2_variants.py:192-197` docstring records it).
- Consumers that will fail without the re-pin (both walk every FLASH_PAIR_LAW row):
  `test_tp2_variants.py:209-246` (value_leaves equality :222, authored count :232)
  and `test_i4r_acceptance.py:138-147` + `:420` (same law data). `SWIFT_TP2_PROFILE`
  is registered at radiance_testlib.py:3000 (render-vs-profile leg).
- `test_resting_lanes.py:367` and `test_receipt_gate.py:590,634` pin swift-tp2
  boot-state/seqs, not the tier — unaffected by the value move itself.

## 4. Docs/comments recording the current value (move or date-annotate)

- `services/gpu/prod/values.yaml:5728-5729` — "the family figure 16384: it lands
  inside the pod cgroup, so the pair below funds it" (needs a dated annotation,
  append-only style per repo convention).
- `charts/radiance/tests/radiance_testlib.py:1818` comment, `:1863` docstring
  ("tier 16384" shared-law sentence — becomes false for the pair), `:1764`
  (TP1 profile docstring — stays true, TP1 untouched).
- `charts/radiance/tests/receipt_gate.py:95` — swift-tp2 lane prose "park tier
  16384" (dated-comment record; annotate per the file's append-only idiom).
- `.agents/notes/radiance-multi-instance-roster.md` — living roster note; the D38
  row (:151) is the precedent text shape for recording an owner tier raise.
- Token equivalence **2410192** appears NOWHERE in the repo (grep: no matches) —
  it is card-only provenance; nothing in-tree to move with it. (D38 recorded its
  own conversion — "16.00 GiB / 2,039,392 parkable tokens" — for the long-context
  lane's different geometry; at i4r/1M-window swift-tp2 geometry the doubled tier
  prints its own boot figure — fleet law is "PRINT ADJUDICATES".)
- `charts/radiance/templates/NOTES.txt:539` mentions the prefix-cache-mib leaf
  joining at D38 — historical, optional to touch.

## 5. Memory-band sizing flag (planner/owner question, not a scout call)

The tier "lands inside the pod cgroup" (:5728 comment). The lane's band is
requests 40Gi / limits 60Gi (`services/gpu/prod/values.yaml:5772-5778`; the
comment at :5761-5764 says the 60Gi ceiling "leaves headroom for the tier copy
spikes" at the 16Gi tier). +16 GiB of host tier against that ceiling is a sizing
question the card does not address; fleet convention is boot-print-adjudicated.
Planner should either record it as an owner-read risk rider or raise it as a
question — the card's ask is the tier byte only.

## 6. Validation commands (repo-shaped)

- `export PATH=$HOME/.local/bin:$PATH` (helm guard for pytest).
- `helm lint charts/radiance` and `helm template charts/radiance`.
- `pytest charts/radiance/tests/` (run per-directory; basenames duplicate across
  chart suites) — the pair-law legs (test_tp2_variants, test_i4r_acceptance) and
  the render-vs-profile leg are the teeth for this change.
- No docker build (no daemon; chart-only change anyway).

## 7. Git state

- Branch: `cf-269-chore-radiance-swift-prefix-cache-32g` (clean tree at scout time).
- Worktree root: `/home/coder/SpencersLab/.agents/worktrees/cf-269-chore-radiance-swift-prefix-cache-32g`;
  HEAD `4f4084911` (== main tip at launch; branch fresh off main).
- Feature folder did not exist at launch; EXPLORE.md created it.

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-chore-radiance-swift-prefix-cache-32g/EXPLORE.md]
commands_run: [grep/read repo probes => pass, git status => pass]
deviations: none
friction: none
open_questions: The 40Gi/60Gi memory band vs a 32 GiB in-pod tier — card silent; boot-print-adjudicated sizing question for planner/owner (EXPLORE §5). Needs research: no.
next_suggested: Plan the single-byte edit at services/gpu/prod/values.yaml:5731 plus the testlib re-pin (SWIFT_TP2_PREFIX_CACHE_MIB wiring + FLASH_PAIR_LAW swift row authored 5→6), validated by pytest charts/radiance/tests + helm lint/template.