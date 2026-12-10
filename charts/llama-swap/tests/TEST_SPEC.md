# TEST_SPEC — llama-swap config-generation (agent-test session, 2026-10-22)

Feature: `.agents/plans/2026/2026-10-feat-llama-swap-config-generation/`
Scope: tests for ALL chunks C01–C05, written before any dev edit. **These
tests are the immutable contract for `agent-dev` / `agent-review`; a test
judged faulty routes back to this session's owner (coord→user), it is never
edited by the coder.**

## 1. Golden capture (C02 timing constraint — pinned CURRENT chart)

Captured 2026-10-22 from branch tip `b2aa2e4b2` (clean tree, no feature edits)
with helm **v3.16.4**, app-template **5.0.1**, per the plan Commands
extract-and-render pattern (`skills/helm-chart-creation/references/mcp-servers.md`):

```sh
python3 -c "import yaml; d=yaml.safe_load(open('services/gpu/prod/values.yaml'))['llama-swap']; yaml.safe_dump(d, open('/tmp/gpu-vals.yaml','w'))"
helm template llama-swap charts/llama-swap -f /tmp/gpu-vals.yaml \
  --set domain=spencerslab.com --set clusterName=gpu \
  --show-only templates/configmap-llama-swap.yaml \
  | <extract .data["config.yaml"] verbatim> > tests/golden/gpu.config.yaml
# same for services/gpu-ai/prod/values.yaml + clusterName=gpu-ai -> gpu-ai.config.yaml
```

The commands ran verbatim except the data-extraction step (the chunk specifies
"config.yaml data extracted", so the golden is the ConfigMap DATA string
itself, not the manifest). Sizes: gpu 24278 B / 40 models; gpu-ai 33152 B / 55
models. **Re-verified byte-identical to a fresh render 2026-10-22 post-capture
(this session)**; helm's `toYaml` emits no comments, which is why parity is
normalized-token equality (cmd shlex multisets, rightmost-wins flag pairing),
never byte equality — plan "Risks / assumptions".

## 2. Files written

| file | chunks | kind |
|---|---|---|
| `charts/llama-swap/tests/llama_swap_testlib.py` | all | helper (renders, goldens, normalization, matrix DSL, approved ID tables) |
| `charts/llama-swap/tests/golden/gpu.config.yaml`, `gpu-ai.config.yaml` | C02 | immutable parity fixtures |
| `charts/llama-swap/tests/test_config_parity.py` (12 tests/23 cases) | C02 | acceptance 1–5 |
| `charts/llama-swap/tests/test_config_schema.py` (12 tests) | C02 | roster schema + composition contract |
| `charts/llama-swap/tests/test_autogen_wiring.py` (13 tests/26 cases) | C03 | acceptance 1,2(render),3,4(pure),5 + reload |
| `charts/llama-swap/tests/fixtures/scanned_synthetic.yaml` | C03 | scanned-half stand-in (shape source-verified from the pinned generator) |
| `charts/llama-swap/tests/test_autogen_integration.py` (8 tests/cases gated) | C03/C04 | real-tool + fleet-image evidence |
| `charts/llama-swap/tests/test_new_roster.py` (13 tests/30 cases) | C04 | acceptance 1–3,6 (render-level) |
| `charts/llama-swap/tests/hf_check.py` | C04 | manual HF re-verification script (+ gated test wrapper) |
| `charts/llama-swap/tests/test_autogen_image.py` (5 hard + 4 gated) | C01 | Dockerfile/renovate contract + build evidence |
| `charts/llama-swap/tests/evidence/c05_expected_evidence.yaml` | C05 | pre-written expected-evidence grep list (see §5 deviations) |

No source file was touched (`git status` shows only `charts/llama-swap/tests/**`).

## 3. Red/green status at write time (full suite, helm on PATH, gates off)

`pytest charts/llama-swap/tests -v` => **61 failed, 68 passed, 12 skipped**
(existing suite untouched and fully green: 33 passed).

### RED now — all 61 fail with implementation-missing messages (none is a
harness/fixture error; spot-checked)

| file | n | first-error text pattern |
|---|---|---|
| test_config_schema.py | 9 | `config.filterPresets missing — schema not implemented`; `raw cmd outside the escape hatch`; `hf=... but golden -hf=...`; `rendered schema-smoke-* has no cmd — ... C02 schema composition renderer is missing` |
| test_autogen_wiring.py | 21 | `initContainer autogen not found — C03 wiring ... not implemented`; `ConfigMap llama-swap-autogen-base not rendered`; `LLAMA_SWAP_CONFIG_DIR missing`; degrade tests fail at the same initContainer lookup |
| test_new_roster.py | 26 | `roster diverges — missing [approved IDs]`; `KeyError: 'qwen3.8-flash-next-*'`; `not rendered in any cluster`; solo/main membership misses |
| test_autogen_image.py | 5 | `containers/llama-swap-autogen/Dockerfile missing — the C01 autogen image is not implemented` (the renovate-regex test fails at the same read) |

### GREEN now — deliberate preservation/invariant contracts (must stay green)

* all 23 `test_config_parity.py` cases (golden vs current render = the
  pre-change identity; they turn red only if C02–C04 disturb the surface —
  that IS their purpose),
* schema: `macros_matrix_hooks_stay_top_level`, `synthetic_raw_cmd_passthrough_verbatim`
  (escape hatch must keep passing through), `schema_smoke_absent_from_parity_renders` (fixture hygiene),
* wiring: `declared_model_ids_are_colon_free` ×2 + `synthetic_scanned_half_disjoint`
  (merge-namespace invariant holds today), `reloader_annotation` ×2,
* roster: `matrix_closure` ×2 (standing invariant, DECISIONS),
  `no_new_model_preloaded` (preload == pinned already),
  `gpu_ai_only_families_absent_from_gpu` (absence already true).

### SKIPPED (12) — evidence gates, by design never hard in CI (see §4)

## 4. Gating matrix & CI reality

CI (`llama-swap-tools-tests.yaml`, ubuntu-24.04): has helm + python3.12 +
network; runs `helm dependency update` then `pytest charts/llama-swap/tests`;
does **not** build/run docker or install the autogen tool (its 20-min budget
includes torch installs + 4 umbrella renders; pulling the multi-GB fleet
image would be a flaky-by-construction validation). Therefore:

* **Hard in CI**: everything helm-render-based (parity, schema incl. synthetic
  composition, wiring incl. degrade-script execution, roster), the C01
  Dockerfile/renovate parses, and the existing suite. Same gate as
  `test_render.py` (helm binary + app-template tgz, else skip).
* **[CR6 RE-BASELINE, CC1 2026-10-24]** evidence-gate inventory 12 -> 1: the
  sole surviving gate is `RUN_HF_CHECK` (see §7quinquies). `LLAMA_SWAP_EVIDENCE`
  and `LLAMA_SWAP_IMAGE_EVIDENCE` retire entirely with the autogen test scope;
  the bullets below are kept as the historical record.
* **Evidence-gated** (skip with printed reason so review knows RAN vs
  DEFERRED, per chunks/C03.md "Tests"):
  * `LLAMA_SWAP_EVIDENCE=1` — builds the pinned-autogen venv (plan Commands
    verbatim) and runs `generate`/`validate`; docker-dependent cases then
    additionally require a daemon (skips with "docker daemon not reachable").
  * `LLAMA_SWAP_IMAGE_EVIDENCE=1` — `docker build containers/llama-swap-autogen`
    + console-script + uid-65532 checks. The PR's `docker-build.yaml` job
    remains the CI build proof (chunks/C01.md).
  * `RUN_HF_CHECK=1` — `hf_check.py` against the HF API (needs HF_TOKEN for
    the gated orcarouter repo).
* **Local proof this session** (helm v3.16.4 + autogen venv on python3.14):
  gated run with `LLAMA_SWAP_EVIDENCE=1` => 3 FAILED (right reason:
  `ConfigMap llama-swap-autogen-base not rendered`) + 5 skipped (docker/HF
  gates) — i.e. the gate mechanics and the venv fixture both work; the stock
  "No models found" exit-1, the generated-half shape, and `validate` on it
  were verified by hand against the pinned tarball (see §5 item 1 for why
  `validate` was re-expressed).
* To reproduce locally: install helm, `helm dependency update charts/llama-swap`,
  `python3 -m pytest charts/llama-swap/tests -v`.

## 5. Documented adaptations of chunk/plan wording (contract preserved,
implementation made checkable — flag any disagreement to coord NOW, since
these tests are immutable downstream)

1. **C03 acceptance 2 "rendered base.yaml passes `llama-swap-config-autogen
   validate`" is not literally implementable**: source + empirical runs prove
   the pinned tool's `validate` accepts llama-swap-config-shaped YAML
   (`models:` must be an object) and REJECTS a base.yaml (`models:` is a path
   list; `Schema violation ... is not of type 'object'`). Re-expressed as:
   base.yaml is schema-correct iff the pinned `generate` parses it and fails
   ONLY with the scan-empty error, never a parse error
   (`test_c03_2_3_base_yaml_parses_and_empty_scan_fails_stock`), plus the
   *generated* half passes `validate`
   (`test_c03_4_scanned_half_generates_validates_and_is_disjoint`), plus the
   fleet image's `-validate` covers the merged pair (gated). Also verified
   empirically: `validate` against the CURRENT declared config fails (tool's
   bundled schema predates v262 `logToStdout: "proxy,http"`, `performance`,
   and doesn't expand macros for the `${PORT}` proxy rule) — a test asserting
   that would be red regardless of any implementation; deliberately excluded.
2. **Parity "Model ID sets equal EXACTLY"** became *golden ⊆ fresh, additions
   ⊆ approved C04 table* + exact-sets assertion in C04
   (`roster_is_exactly_golden_plus_approved_table`) — at C02 acceptance time
   the two are identical (no additions exist), and the single immutable suite
   stays valid across waves instead of demanding a test edit at C04.
3. **C02 criterion 3's "16 gpu-ai-local IDs"**: the merged pre-change render
   holds 55 = chart 40 + **15** net-local keys (5 of the block's 20 keys
   override chart IDs). Golden capture is ground truth; the inventory test
   pins 40/55 and names the 15.
4. **C05's "agent-test pre-writes the expected-evidence grep list into this
   chunk"** conflicts with the test role's hard rule (no writes under
   `.agents/plans/`): the list lives at
   `charts/llama-swap/tests/evidence/c05_expected_evidence.yaml`; coord
   should reference it from the chunk at next STATE touch.
5. **C04 conditionals are deliberately NOT asserted** (either outcome is
   compliant, so a hard assert would mis-red one branch): orca-q6 MTP pattern
   (embedded vs `-hfd MTP-draft` vs none), 122B MTP (prithivMLmods filename
   regex), `-ot` regex FIT itself (flash-next accepts `${moe}` OR `${fn-moe}`
   OR an emitted `-ot` token). Those findings belong in chunks/C04.md notes.
6. **Synthetic schema smoke fixtures** (`schema-smoke-*`) are overlay-only
   (`-f` injection in tests) — never present in the parity/golden renders
   (guarded by its own test) so they cannot pollute acceptance comparisons.
7. Degrade-script execution tests run the RENDERED initContainer command in a
   sandbox with pinned-path rewriting (`/app/gen`, `/app/autogen`, `/models`)
   and a stub CLI; this pins the fail-open BEHAVIOR (exit 0 + comment-only
   file) for both dev's quick-find branch and its generate-failure branch —
   either implementation passes, a crashlooping one fails.
8. `use`-macro composition may render as `${macro}` references (golden
   byte-stream shape) or pre-expanded, as long as the resolved token stream
   matches; enforced via `render_macro_or_literal` (macro reference OR all
   expanded tokens present).

## 6. Trace: acceptance criteria -> tests

* C02-1 -> parity `helm_lint_passes` + `cluster_render_produces_configmap`
* C02-2 -> parity `model_id_sets_equal`, `cmd_flag_multisets_parity`,
  `per_model_fields_deep_equal`, `config_layer_macros_matrix_hooks_scalars`
* C02-3 -> parity `golden_baselines_match_plan_inventory`, `ids_survive`,
  `consumer_aliases_survive`, `vl_workload_setparams_by_id_keys`,
  `matrix_referential_closure` (+ absence of colon IDs in wiring)
* C02-4 -> parity `gpu_disabled_entries_byte_identical_echo` (6 entries,
  golden strings; extended by roster `35b_bf16_gpu_disabled_failfast` for the
  new one)
* C02-5 -> parity `no_override_sentinel_in_rendered_config`
* C02 schema tasks -> all of test_config_schema.py
* C03-1 -> [CR6 RETIRED — autogen machinery removed by user ruling, §7quinquies] wiring `initcontainer_autogen_pinned_image/security/mounts`,
  `volumes_gen_emptydir_base_configmap`, `main_env_gains_only_config_dir`
* C03-2 -> [CR6 RETIRED — base.yaml ConfigMap gone] wiring base.yaml 4 tests (render half) + integration
  `base_yaml_parses` (tool half; deviation §5.1)
* C03-3 -> [CR6 RETIRED — no scanned half to generate] integration `base_yaml_parses_and_empty_scan_fails_stock` (stock
  behavior, gated) + wiring `degrade_*` ×3 (script contract, hard)
* C03-4 -> [CR6 RETIRED — two-file merge invariant inert; P1's exact colon-free CATALOG subsumes] wiring `declared_model_ids_are_colon_free`,
  `synthetic_scanned_half_disjoint_from_declared` (pure) + integration
  `scanned_half_generates_validates_and_is_disjoint`,
  `merged_declared_plus_scanned_validates` (gated)
* C03-5 -> [CR6 RETIRED — single-file config, no merge surface] wiring base.yaml forbidden/scalar keys + integration
  `declared_only_with_empty_config_dir_validates` (gated)
* C03 reload task -> RE-HOMED (CC1): schema `test_cr6_reloader_guard_declared_scope` ×2 — the reload mechanism is what CR6 KEEPS (single-CM scope; BASE_CM leg deleted) — was wiring `reloader_annotation_covers_both_configmaps`
* C04-1 -> roster `roster_is_exactly_golden_plus_approved_table`,
  `exact_hf_ref_per_approved_id` ×16, `flashnext_mtp_draft_wired`,
  `gpu_ai_only_families_absent_from_gpu`, `flashnext_matrix_placement`,
  `orca_and_122b_solo`, `35b_ladder_matrix_membership`,
  `no_new_model_preloaded`, `big_family_ttl_300_and_ladder_ttl_0`,
  `vision_capabilities_declared`, `35b_q6_q8_gpu_tuned_regime`,
  `35b_bf16_gpu_disabled_failfast` (+ `hf_repo_tags_resolve` — CR6-RETAINED, re-homed to `test_hf_liveness.py`, RUN_HF_CHECK-only gate)
* C04-2 -> parity tests (old IDs unchanged) + roster exact-set test
* C04-3 -> roster `matrix_closure_after_additions` ×2 (+ parity same-named)
* C04-4 -> [CR6 RETIRED BY USER RULING 2026-10-24 — pod boot on-cluster IS the fleet -validate proof; operator-side -validate demoted to a C05 runbook step] integration `full_roster_declared_validates` ×2 (gated)
* C04-6 -> parity + `helm_lint` (existing green suite is the CI gate)
* C01-1..4 -> [CR6 RETIRED — containers/llama-swap-autogen deleted with the machinery; C01 history stands as the landed record] image `dockerfile_exists`, `fleet_consistent_base_pin`,
  `renovate_gitrefs_pin_matches_repo_custom_manager` (runs the repo's own
  renovate.json regex against the Dockerfile), `immutable_install_from_pinned_commit`,
  `nonroot_uid_and_entrypoint` (hard) + `console_script_on_path*`,
  `runs_as_uid_65532` (gated; PR docker-build job = CI build proof)
* C05 -> `tests/evidence/c05_expected_evidence.yaml` (manual, post-merge;
  no automatable pre-merge test per its chunk text)

## 7. Amendments (test-writer session, user-ratified, 2026-10-23)

Coord routed C02 dev's two `validation_at_fault` claims back to the sole test
author. Both verified against the goldens + the landed implementation
(commit `1bc243e53`) before amending: each was unsatisfiable by any
golden-preserving implementation, i.e. test-faulty, not dev-error.

* **(A) `test_c02_gpuai_block_escape_hatch_is_exactly_rana`** — old
  `count("-hf") == 1` counted the substring, and the golden rana exec line
  (byte-pinned by the green parity multiset test) legitimately contains
  `-hf` twice: standalone plus inside `-hfd`. Amended to whitespace-delimited
  token counting: exactly one `-hf` primary AND exactly one `-hfd` draft —
  the original intent (one primary download + one borrowed-MTP draft, one-physical-line
  exec invariant) is unchanged and now actually expressed.
* **(B) `test_c02_chart_composition_hf_refs_match_golden`** — old loop read
  every chart model's `-hf` from the golden **GPU** render, but the six
  `GPU_DISABLED_IDS` entries' golden GPU cmd is the fail-fast echo (no `-hf`
  token by design). Amended to source those six from the golden **GPU-AI**
  render (where the chart default survives untouched) — full conversion-fidelity
  coverage preserved, no exclusions.
* **Ratified as C02 contract resolution (dev deviation 1):** the `disabled:`
  schema value carries the FULL message that follows the model id, and the
  template composes `/bin/sh -c "echo '<id> <message>' >&2; exit 1"` —
  golden-BYTE-exact beats the chunk sketch (`<id> disabled on this box:
  <reason>.`), which conflicted with acceptance 4's byte-identical echo
  requirement. Verified wording-compatible with C04's
  `test_c04_1_35b_bf16_gpu_disabled_failfast` (asserts fail-fast SHAPE + id +
  "disabled" + "8GiB"/"8 GiB" in the echo body — never the sketch template)
  and with `test_c02_synthetic_precedence_disabled_wins` (both now green).
  Coord/plan: mirror this into DECISIONS.md (test role writes no plan-folder
  files).

Re-run after amending: `test_config_schema.py` 12/12, `test_config_parity.py`
23/23, full suite **47 failed / 82 passed / 12 skipped** — the 47 reds are
exactly 21 C03-wiring + 26 C04-roster (implementation-missing), the 12 skips
are the evidence gates of §4, and all C01 hard parses + the untouched existing
suite are green.

* **(C) `_init_script` off-by-one (amended 2026-10-23, coord-routed after C03
  dev).** The `-c` extraction `argv[len(argv) - 1 - argv[::-1].index("-c")]`
  evaluated to the `"-c"` token itself, so all three degrade-script contracts
  compared `"-c"` against sandbox content (`assert '<tmp>/sb' in '-c'`) and
  were unsatisfiable by any implementation. Fixed to the one-token index
  `argv[len(argv) - argv[::-1].index("-c")]`; assertions and sandbox mechanics
  are untouched, and both extractor branches (argv with `-c`, argv without →
  newline-join) still keep the §7.7 "either implementation passes" promise.
  Verified dev-is-innocent before amending: the rendered initContainer argv is
  `["/bin/sh", "-c", "<script>"]`, the corrected extraction yields the real
  fail-open script, and the contracts now PASS against it — degrade behavior
  (exit 0 + comment-only file on empty scan / on generate failure; generated
  content preserved on success) is genuinely implemented, not papered over.
  Post-fix bars: wiring **26/26**, full suite **26 failed / 103 passed /
  12 skipped** (reds = C04 roster only), `LLAMA_SWAP_EVIDENCE=1` integration
  subset **3 passed / 5 skipped** (docker/HF gates deferred per user waiver —
  merged `-validate` evidence is C05-cluster-side, DECISIONS to mirror).

* **(D) `test_c04_1_exact_hf_ref_per_approved_id[ornith-1.5-35b-a3b-bf16]`
  (amended 2026-10-23, coord-routed with E/F after C04 dev).** The loop read
  the `-hf` ref from the entry's primary cluster render, but the plan itself
  makes that gpu entry a `disabled:` fail-fast echo — mutually unsatisfiable
  with `test_c04_1_35b_bf16_gpu_disabled_failfast` (green), same class as
  ratified B. Fixed by cross-reading the ref from the live cluster when the
  primary render is fail-fast shaped; presence/shape stay pinned by the
  dedicated test. A probe over all 16 approved IDs (§7quinquies carry-fix: '17' was a miscount — C04_HF_REFS holds 16) confirmed exactly one
  fail-fast-shaped primary render (gpu/bf16) — no other ID's routing changed.
* **(E) `test_c02_2_config_layer_macros_matrix_hooks_scalars`** — whole-
  matrix equality vs golden contradicted C04 by design (its tasks add vars and
  main/solo alternation; the three roster placement tests that are GREEN
  require exactly those additions). Re-expressed as additive preservation:
  every golden var maps unchanged, no golden set vanishes or renames, no
  golden membership is dropped. Verified lossless against the C04 render
  first: the delta is pure additions (7 new gpu vars / +7 main members; 14 new
  gpu-ai vars / +6 main +8 solo, zero removals). New-membership exactness
  remains with the roster tests — the originally designed division of labor.
  macros/hooks/scalars assertions untouched.
* **(F) `hf_check.py::_tag_resolves`** — the frozen resolver implemented
  stem-startswith/dir-equal while its docstring promised llama.cpp's loose
  match; the live run reproduced dev's claim exactly: **97/117 false-MISSING**,
  including 12 pre-C04 production refs (`qwen38-orca`, kat trio, VLs) — the
  defect predates C04 (the tool was never exercised against a full render
  before). TEST-FAULTY. Fixed by mirroring the loader from raw source
  (common/download.cpp at 889edf43): `-hf` = `find_best_model` —
  case-insensitive regex `TAG[.-]` over the full path, candidates = `.gguf`
  whose basename lacks the CASE-SENSITIVE sidecar tokens
  (mmproj/imatrix/mtp-/eagle3-/dflash-/dspark-), sharded models via the
  -00001-of-NNNNN primary only, empty tag falls back Q4_K_M->Q8_0->first;
  `-hfd` = the DRAFT path (arg.cpp:411 sets download_mtp;
  `find_best_sibling(primary="", "mtp-", tag)`) — root-level `.gguf`
  containing case-sensitive `mtp-`, with the named sidecar required for churn
  sensitivity (the loader would silently pick a different draft otherwise).
  Live re-run: **117/117 refs resolve, zero problems** — which also
  re-confirms zero true negatives (no repo lookup errors, every wired
  repo:TAG still exists). Adversarial probes confirm no over-resolving:
  absent tags MISS, the `Q2_K`-vs-`Q2_K_XL` boundary is honored, sidecar-named
  files are not selectable as models, uppercase `MTP-…` is NOT a valid `-hfd`
  target (loader keyword is case-sensitive — C05 runbook note if the orca
  `-hfd MTP-draft.gguf` fallback is ever wired), nested mtp files MISS.

Post-D/E/F bar: full suite **0 failed / 129 passed / 12 skipped** (parity 23,
schema 12, wiring 26, roster 30, image 5P/4S, existing CI 33);
`RUN_HF_CHECK=1 LLAMA_SWAP_EVIDENCE=1 -k hf_repo_tags_resolve` **1 passed**;
`LLAMA_SWAP_EVIDENCE=1 -k autogen_integration` **3 passed / 5 skipped**
(docker/HF gates per waiver). No values/source change was demanded or made —
the C04 implementation satisfies the contract after D/E/F.


## 7bis. REPLAN 2026-10-24 rebase — amendments G..M (CA1, test-writer session; user-routed)

Chunk: `chunks/CA1.md`. Ground truth: plan REPLAN sections CR1-CR4 + DECISIONS
2026-10-24 rulings. Goldens: byte-untouched (`git diff -- .../golden` EMPTY,
re-verified). P2 cmd-parity bar: normalization + token-multiset equality code
retained VERBATIM — the loop keys change, the comparison does not.

* **(G) `llama_swap_testlib.py` — frozen replan tables.** NEW: `REMOVED_IDS`
  (13, verbatim CR3/DECISIONS set: coder duo + coder-next-ablit + kat trio +
  kat-1m trio + ruling-B qwen3-30b-a3b duo + qwen3-8b duo), `CATALOG_IDS`
  (58 = golden-union ∪ C04-approved − REMOVED = 38 chart-side + 20 gpu-ai-local),
  `GPUAI_LOCAL_CATALOG_IDS` (20), `GPU_ECHO_IDS` (24), `GPU_ENABLED_IDS` derived
  (34), `ENABLEMENT` {"gpu": 34/24, "gpu-ai": 58/0}, `ENTRYPOINT_FILE`,
  `is_echo_cmd()`. CHANGED: `GPU_DISABLED_IDS` 6 → the 3 ruling-B survivors
  (byte-pinned P3 list; old six preserved as `GPU_DISABLED_IDS_PRE_REPLAN`).
  Arithmetic vs goldens pinned by new table-audit test (green by design —
  acceptance 5 support).
* **(H) `test_config_parity.py` — P1-P6.**
  - old `model_id_sets_equal` (golden-subset + bounded C04 additions) → **P1**:
    rendered set == CATALOG exactly, both clusters [red: CA2/CA3].
  - old per-ID `ids_survive_in_fresh_render` (golden ⊆ fresh) → survivors-only
    (golden − REMOVED ⊆ fresh); strictness preserved by P1.
  - cmd + fields tests: comparison code UNCHANGED verbatim; loop now skips
    REMOVED (they leave the render under P1/P4 — skipping cannot mask a live
    divergence since presence is exact-set-pinned) [P2, green-at-handoff by
    design: preservation bar].
  - old byte-echo test (6 DISABLED) → P3 over the 3 survivors [green-at-handoff].
  - old `_assert_matrix_preserved` (amendment E) → **P6**: additive
    preservation MODULO REMOVED (vars/sets/membership checks now skip ruled
    ids; every SURVIVING mapping must still hold). macros/hooks/top-level
    scalars assertions untouched [green-at-handoff].
  - NEW **P4**: REMOVED ∩ (models ∪ matrix.vars-values ∪ preload) == ∅ per
    cluster [red: CA3].
  - NEW **P5**: catalog ids outside a cluster's golden are echoes (shape +
    id-prefixed, message NOT pinned) where the cluster disables them and live
    cmds where enabled — the isolation-flip expression [red gpu: CA2; gpu-ai
    green-at-handoff (ladder ids live, ENABLEMENT-consistent)].
  - NEW table-audit test (G arithmetic + survivors cross-check) [green].
  - UNTOUCHED: criterion-1 lint/renders, golden-inventory historical audit,
    aliases, VL setParamsByID render-side, closure, sentinel.
* **(I) `test_config_schema.py` — families.**
  - value-shape reads re-pointed `config.models` → `config.families`
    (derivation coverage == CATALOG; per-rung effective `hf`/`draft` vs golden
    with B/D-style live-golden routing; 12 VL rungs reference
    `filters: vl-workload` at family-or-rung level) [red: CA2].
  - NEW family-contract render tests (overlay-injected `smokefam`): ID
    derivation + `id:` override; family<rung field merge (ttl/use);
    enablement flip at either level + `disabled` beats `enabled` + default
    "not enabled" echo (substring only — message not pinned); raw
    `config.models.<id>` merge-OVER-expansion; duplicate derived ID FAILS the
    render (`pytest.raises`); `families` key stripped from rendered output
    [all red: CA2 — HEAD leaks the key and ignores families].
  - gpu-ai block test: the per-entry `assert "hf" in m` loop IS removed
    (round-1's patch silently no-oped here — caught by the review audit as
    Major-3; round 2 executed the ruled intent). NOT a weakening:
    service-layer re-declaration (dev deviation-3) is superseded by
    chart-side families coverage (above) + render-side P2; a post-CA2 partial
    override may legitimately omit hf (CR1.5). Raw set == {rana} and the
    one-line-exec + -hf/-hfd token bars retained verbatim.
  - Round-2 (review majors 1/4 + minors 5): the golden-cross-check skips the
    16 catalog IDs absent from BOTH pre-C04 goldens (their ref coverage stays
    pinned by test_new_roster.test_c04_1_exact_hf_ref_per_approved_id — a
    guaranteed post-CA2 KeyError removed, zero assertions lost);
    `test_fam_derivation_and_id_override` now asserts `id:` REPLACES the
    derived name (`f"{FAM}-q8" not in models`) instead of the old
    `f"{FAM}-off" not in models` clause, which was mutually unsatisfiable
    with the enablement test's CR1.4 echo requirement (Major 4 — the
    enablement test owns `off`); duplicate-ID check uses the shared
    `L.render_rc` (explicit rc + CA2-named message) instead of pytest.raises;
    all four previously message-thin fam tests now name CA2 literally
    (acceptance-1 wording made true, not just sampled-per-file).
  - placement test: models loop made tolerant of CA2 (`config.models` may
    vanish) + extended to families entries [green-at-handoff].
  - UNTOUCHED: per-ID composition/precedence/ttl-proxy/raw passthrough render
    bars (escape-hatch + override layer semantics survive the rebase),
    filterPresets value test, smoke-absent guard.
* **(J) `test_new_roster.py`.**
  - isolation flip: `gpu_ai_only_families_absent_from_gpu` →
    `..._present_as_echo_on_gpu` (present + fail-fast shape + id-prefixed)
    [red: CA2].
  - exact-set test expected → frozen CATALOG (58) both clusters [red: CA2/CA3].
  - per-ID -hf refs: routing generalized from fixed-D fallback to ENABLEMENT
    lookup (read the cluster where the rung is enabled; assert non-echo there)
    [green-at-handoff; CA2-safe by construction].
  - ttl test: presence-assert via ENABLEMENT-consistent `.get` (red would
    name CA2 if a ladder id vanished) [green-at-handoff].
  - UNTOUCHED: matrix placement (flashnext solo/absent, ladder membership),
    preload table, tuned regime, bf16 fail-fast, closure, capabilities.
* **(K) `test_autogen_wiring.py` — entrypoint rebase (CR4).**
  - removed: `_init_script`/`_sandbox` render-extraction machinery (the
    script leaves the yaml under CA4; the C-render-execution promise of §7.7
    transfers to executing the REPO file directly). RETAINED: the
    `_comment_only` predicate (a contract checker the NEW degrade tests use —
    round 1's span-edit dropped it, review Major-2 caught it, round 2
    restored it verbatim from d3e39b237; without it the two degrade contracts
    would NameError post-CA4 regardless of entrypoint.sh).
  - Round-2: the local `_render_rc` moved to testlib as shared
    `render_rc(cluster, overlay)` (schema's duplicate-ID test reuses it);
    duplicate `import os` lines, the no-op `import json`/`del json`, and an
    unused mkdir swept; the command-tripwire probe docstring now matches the
    recorded observation (green at handoff via the C03 script guard — a
    behavioral bar CA4 must keep green under the args guard).
  - degrade trio re-expressed against `containers/llama-swap-autogen/
    entrypoint.sh` invoked with the CR4 flags + stub CLI on PATH; SAME three
    contracts (empty-scan → comment-only + rc0; generate rc≠0 → degrade file
    + rc0; generate rc0 → content preserved) [red: CA4 — file absent; note
    stub constants FAIL_STUB/OK_STUB restored with the original shapes].
  - NEW: usage-error contract (missing --out → rc≠0 + message; degrade-rc0
    reserved for scan-empty/generate-fail ONLY) [red: CA4];
    `--home` drives generator HOME (C03 finding #1 made CLI-explicit)
    [red: CA4]; args-not-command pod shape (no command; --scan-dir set ==
    base.yaml models == scanPaths; --base/--out/--home pinned) [red ×2: CA4].
  - NEW drift probes (render-must-fail): scanPaths-vs-args disagreement; any
    initContainer `command:` (tripwire). OBSERVED STATE AT HANDOFF: both
    GREEN — HEAD's C03-era script-based guard fails these renders for the old
    mechanism reason; they are behavioral bars CA4 must keep green with the
    args-based guard (review re-checks post-CA4; a post-CA4 RED here means
    the guard lost coverage).
  - UNTOUCHED: image/security/mounts/volumes/env/base.yaml/colon-free/
    disjoint/reloader (C03 landed surface — all 25 greens stay).
* **(L) `test_autogen_image.py`.** ENTRYPOINT contract flipped: old
  `ENTRYPOINT .*llama-swap-config-autogen` → exec-form `ENTRYPOINT
  ["/entrypoint.sh"]` + `COPY entrypoint.sh` + repo file exists with `#!/bin/sh`
  shebang + exec bit (in-tree chmod or Dockerfile chmod/--chmod) [red: CA4];
  console-script-on-PATH retained as pip-install-line assertion + gated
  `--entrypoint llama-swap-config-autogen` docker checks stay (unchanged).
* **(M) `tests/evidence/c05_expected_evidence.yaml`** rebased wholesale onto
  CR2/CR3/CR4 expectations: counts 47/71 → 58 both (34 live + 24 echoes gpu;
  58 live gpu-ai); /v1/models superset + echo spot-proof step; args-driven
  initContainer + usage-vs-degrade distinction; removal grep list (13);
  CA3 consumer-sweep diff check (minuspod survivor verified-not-edited,
  pipeline-models rows delete-only + regenerated mirror); machine-global
  13+9 dangling enumeration (user-owned); runbook addenda (measure-on-cluster,
  uppercase-MTP caveat, picker widenings, rollback).

Handoff bars (CA1, 2026-10-24, helm v3.16.4 + app-template 5.0.1 from
/tmp/opencode): full suite **25 failed / 122 passed / 12 skipped**. Red set:
parity 5 (P1×2 → CA2/CA3, P4×2 → CA3, P5×1 gpu → CA2); schema 9 (value-shape
families 3 + family-contract renders 6 → CA2); roster 3 (exact-set ×2 →
CA2/CA3, isolation flip ×1 → CA2); wiring 7 (degrade trio 3 + usage 1 +
--home 1 + args-not-command 2 → CA4); image 1 (entrypoint relocation → CA4).
The two drift-behavior probes are GREEN at handoff via the C03 script-based
guard and must stay green post-CA4 under the args guard (review re-checks).
12 skips = unchanged evidence gates; existing CI files 33 green — zero
collateral. Every red message names its owning chunk (CA2/CA3/CA4), sampled
per file.


**Round-2 addendum (review r1, 2026-10-24, CHANGES_REQUESTED -> fixed same
session):** majors 1-4 + minors 5-6 + nit 7 all applied tests-only: (1)
golden-absent skip in the hf-cross-check (16 ids; roster keeps coverage); (2)
`_comment_only` restored verbatim; (3) the `assert "hf" in m` service-layer
loop actually removed (choice: execute the ruled intent, as §7bis-I and
CR1.5 already recorded — chart-side + P2 coverage strictly supersedes); (4)
derivation-test `off` clause replaced by the `id:`-replaces assertion (the
enablement test owns the echo, resolving the mutually-unsatisfiable pair);
(5) four schema reds gained literal CA2-named assertion messages; (6)
tripwire-probe docstring reconciled with §7bis-K's recorded observation; (7)
nits swept (`fam and ''` f-string -> plain derivation, shared render_rc into
testlib, duplicate imports/no-op json/unused mkdir removed; testlib soft
line-count ceiling acknowledged, no action). Post-fix bars: full suite
**25 failed / 122 passed / 12 skipped — red set NAME-IDENTICAL to the round-1
handoff**, zero NameErrors, goldens diff empty, integration gates 3p/5s
unchanged.


## 7ter. CA2 contract fixes — amendments N/G1 + O/G2 (test-writer session, 2026-10-24, user-routed)

CA2 dev (bda8c992a + 0602a2f49) landed the family catalog at 2f/145p/12s and
raised the two survivors as validation_at_fault. Both independently verified
BEFORE amending — both TEST-FAULTY, no dev error (dev's values satisfy every
bar once the test-side defects are corrected; dev is credited with a
compliant implementation, incl. the inert-but-documented rana chart rung
carrying the real hf/draft, deviation 1).

* **N (=G1) `test_c02_chart_models_are_composition_or_documented_escape_hatch`
  offender loop** — OLD: `for fam, spec in cfg["families"].items(): fam = fam
  or {}; for quant, rung in (fam.get("quants")...) ; merged = {**(fam or {}),
  **(rung or {})}` — read `.get`/`**` off the family KEY string: guaranteed
  `AttributeError: 'str' object has no attribute 'get'` for ANY families
  implementation (masked at handoff because the `assert cfg.get("families")`
  line above short-circuited first, and my round-1/-2 satisfiability sims
  never executed the loop against a real families dict). NEW: loop reads the
  SPEC dict (`spec.get("quants")`, `{**(spec or {}), **(rung or {})}`); the
  key stays only for the CR1.1 `f"{fam}-{quant}"` derivation. Intent and
  assertions unchanged — same rule, now actually executable; verified 0
  offenders against dev's chart values before applying.
* **O (=G2) `test_c02_chart_composition_hf_refs_match_golden` golden-`-hf`
  assert vs opaque bootstraps** — OLD: `assert cmd_flag_value(golden, "-hf")`
  for every rung. qwen38-rana's golden cmd is the raw `/bin/sh -c`
  multi-curl bootstrap: shlex keeps the quoted script ONE opaque token
  (correctly — that is llama-swap's SanitizeCommand shape), so no standalone
  `-hf` token can exist, while P1 + CR1 make rana a chart-side family rung
  with a real `hf` field. No compliant implementation could pass — structural
  contradiction, same class as ratified defect A (and it was MY round-1
  re-expression that moved rana into this loop without generalizing the
  extraction). NEW: when the token search finds no `-hf`, route through the
  token-boundary regexes `(?:^|\s)-hf\s+(\S+)` / `(?:^|\s)-hfd\s+(\S+)`
  over the raw text, rightmost match (llama.cpp effective-flag semantics,
  consistent with `cmd_flag_value`); the loud assert stays if NEITHER
  mechanism finds a ref. Verified: golden rana exec-line refs
  (`mradermacher/Qwen3.8-27B-RANA-abliterated-GGUF:Q6_K` +
  `ggml-org/Qwen3.8-27B-GGUF:mtp-Qwen3.8-27B-Q8_0.gguf`) == dev's chart rung
  hf/draft exactly; 41 routed ids green. Coverage strictly grows (ana's rung
  refs are now checked where previously the loop would have crashed or
  skipped).
* **Method correction (adopting CA2 dev's friction finding):** satisfiability
  simulation for amendments that rewrite value-shape loops must EXECUTE
  against a live implementation fixture (or a synthetic fixture of the final
  shape), not just mental/py-mini sims over goldens — the G1 str-attribute and
  G2 shlex-opacity classes both hid behind "the loop would run after CA2".
  Recorded for all future amendments; review audits amended loops against
  executed fixtures.
* **Carry-forward closed (§7bis-K):** both drift probes re-verified green at
  0602a2f49 UNDER CA4's new args-based guard (chart autogen container is
  command-free; the line-1045 `command:` belongs to the tools sidecar, outside
  the tripwire's scope), and `RUN_HF_CHECK=1` live verification passes against
  the post-CA2 renders.

Bars after N/O: full suite **0 failed / 147 passed / 12 skipped — the first
fully-green suite of the ticket** (parity 28/28, schema 18/18, wiring 32/32,
roster 30/30, image 6P+4S, existing CI 33, gates 8S; LLAMA_SWAP_EVIDENCE=1
autogen_integration 3P/5S; goldens diff empty). No assertion was weakened in
either amendment; G1 restored an intended-execution crash, G2 added a routing
branch with the loud assert retained.


## 7quater. CR5 contract amendment — CB1 (test-writer session, 2026-10-24)

Ground truth: plan "REPLAN ROUND 2 (CR5)" + user rulings (Option 2; RELAX P2
for display fields; free-16 full normalization) in DECISIONS 2026-10-24.
Goldens byte-untouched (diff empty, re-verified). cmd-token machinery
(`cmd_tokens`/`model_tokens`) untouched by this amendment — mechanically
diffed clean, the un-bent bar.

Assertions old-vs-new (deletion audit — exactly ONE scope removal, compensated):

* **P (user-ratified relaxation, the only one):**
  `test_c02_2_per_model_fields_deep_equal` — OLD: every non-cmd key incl.
  `name`/`description` deep-equal vs golden. NEW: those two keys excised from
  both sides before the compare (`_strip_display`). REPLACED BY (not bare):
  S1/S2/S3 below + the CR5 per-id before/after display table the user reviews
  pre-PR (plan bar 2). All other non-cmd fields (ttl/proxy/aliases/
  capabilities/filters/checkEndpoint/env) keep the golden deep-equal UNBENTED;
  P1/P2-cmd/P3/P4/P5/P6 untouched.
* **S1 `test_cr5_display_presence[2]`** — every catalog id on both cluster
  renders carries non-empty name AND description (58×2 ids × 2 fields).
  GREEN at CB1 handoff (probed: zero gaps), must stay green post-CB2 — the
  anti-vanishing bar for CB2 deleting display lines.
* **S2 `test_cr5_display_name_grammar[2]`** — non-exempt ids with an effective
  `-hf` ref (opaque-script fallback per ratified G2 machinery) must carry
  "(...TAG...)" in the name. Exemptions: raw-cmd escape ids {whisper, rana}
  and the cluster's models-layer name/description overrides (computed from
  service values, not hardcoded). Echo ids without a ref: name rule skipped
  (P5 owns echo shape; S1 covers their text). GREEN at handoff against HEAD's
  explicit text (probed: zero violations) AND guaranteed by the CB2 grammar.
* **S3 `test_cr5_ladder_descriptions_mention_tag[2]`** — desc-TAG obligation
  scoped to LADDER rungs: quant key ∈ {q3,q4,q5,q6,q8,bf16} via
  `id_family_index(chart values)`; live cmd; not models-overridden/escape;
  family not in `DESC_PROSE_EXEMPT_FAMILIES` =
  {qwen3.8-flash-next-orca} (gated-repo/HF_TOKEN caveat is prose data the
  grammar cannot carry — ruling 3 normalizes its NAME, the before/after table
  is the human review of its desc). GREEN at handoff (probed: HEAD clean once
  fn-orca exempted); CB2 grammar `{descBase}, {TAG} quant` satisfies by
  construction. Scope is family/key-DRIVEN data, no per-string exemptions.
* **T1 offenders rule (`test_c02_chart_models_are_...escape_hatch`)** — OLD:
  `hf` literal required. NEW: resolves via `L.rung_effective_ref` (literal OR
  repo|hfRepo + tag|tagCultures[tagCulture][quant]; maps read ONLY from chart
  values `config.tagCultures` — single source, no test-side copy; absent at
  HEAD ⇒ resolves to literals ⇒ shape-tolerant, GREEN both states).
* **T2 `test_c02_chart_composition_hf_refs_match_golden`** — eff comparison now
  uses the same `rung_effective_ref` vs golden `-hf` (B/D/G2 routing
  unchanged; refs are cmd-side contract — NOT relaxed). `draft` stays
  full-literal per CR5. GREEN both states (HEAD literals; CB2 shorthand must
  resolve to the same strings — that IS the fidelity bar).
* **U-1 `test_fam_key_stripped_from_rendered_output` extended** — banned
  top-level now {families, filterPresets, tagCultures}; banned per-entry keys =
  `NEW_SCHEMA_KEYS` (dispName/descBase/descTail/size/disp/suffix/hfRepo/
  tagCulture/tag/repo). GREEN at handoff on the real+SMoke render (keys
  absent today); CB2 must keep it green while introducing them values-side.
* **U-2 `test_cr5_shorthand_composition_render`** — synthetic FINAL-SHAPE
  family (§7ter method executed: fixture mirrors CB2's prescribed schema —
  hfRepo + tagCulture + culture map + repo/tag exceptions + size/suffix/draft/
  spec slots): asserts composed `-hf` refs, `(TAG)` name, MTP marker derives
  from draft/spec ONLY, suffix + size carried as data, no schema-key leak.
  RED at CB1 handoff naming CB2 (probed HEAD behavior: no composition, vocab
  keys leaked, rc=0 — the red is implementation-missing, verified message
  `culture-composed ref wrong: None (CB2)`).
* **U-3 `test_cr5_unresolvable_rung_fails_render`** — loud-offender rule (G1
  precedent): unresolvable rung (no ref/cmd/disabled) must fail the render.
  RED at handoff naming CB2 (probed: HEAD renders rc=0).

Classification per CB1 acceptance 2: red set == {U-2, U-3} (CB2-owned,
shorthand/stripping machinery); {P-modified, S1-S3, T1-T2, U-1} GREEN at
handoff by design (relaxation-restatement + replacement + shape tolerance).
Handoff bars (2026-10-24, helm v3.16.4): full suite **2 failed / 153 passed /
12 skipped**; per file: parity 34P, schema 18P/2F, wiring 32P, roster 30P,
image 6P/4S, existing CI 33P; gates `LLAMA_SWAP_EVIDENCE=1` 3P/5S; goldens
diff empty; no assertion outside P's two display keys was removed — review
audits this entry assertion-for-assertion (A–O precedent). CB2 completion bar:
0 failed / 155 passed / 12 skipped (§7quinquies carry-fix: '159' was a miscount) with the CR5 render-invariance + display
table bars (plan "CR5 controlling bars").


## 7quinquies. CC1 retirement ledger — CR6 autogen scope deleted (test session, 2026-10-24)

Ruling of record: DECISIONS 2026-10-24 "CR6" + plan "CR6 user rulings" — the user
removed the autogen machinery entirely and ADDITIONALLY ruled
`test_c04_4_full_roster_declared_validates` retired (superseding the planner's
keep-c04_4 posture: pod boot on-cluster is the only fleet -validate proof; C05
keeps the config-load observation). Every retirement below maps old -> WHY;
nothing kept was weakened (audit note at the end).

Retired files (chunk-origin; why = CR6 declared-only ruling):
* `test_autogen_wiring.py` — 32 cases retired (C03/CA4 wiring): init image /
  securityContext / mounts / volumes, CONFIG_DIR env, base.yaml ×4, degrade trio,
  usage-error, --home, args-not-command, drift probes ×2, synthetic-scanned
  disjoint, colon-free-ID ×2 (invariant exists only under the two-file merge; P1's
  exact colon-free CATALOG subsumes it). RE-HOMED ×2: reloader guard -> schema
  `test_cr6_reloader_guard_declared_scope[gpu|gpu-ai]` (auto-annotation OR explicit
  match naming `llama-swap-config` ONLY — BASE_CM leg deleted with the second CM).
* `test_autogen_image.py` — 10 cases (6P/4S): parses the Dockerfile CC2 deletes;
  `LLAMA_SWAP_IMAGE_EVIDENCE` retires with the file.
* `test_autogen_integration.py` — retired: `c03_2_3_base_yaml_*` ×2,
  `c03_4_scanned_half_*`, `c03_4_merged_declared_plus_scanned_validates`
  (final-4 nit-3 ledger-completion: was covered by file-level retirement + §6
  C03-4 trace; named explicitly so the item-by-item enumeration is complete),
  `c03_5_declared_only_empty_config_dir`,
  `c04_4_full_roster_declared_validates` ×2 (USER-RULED), `autogen_cli` venv +
  `fleet_image` fixtures. RE-HOMED: `test_c04_1_hf_repo_tags_resolve` ->
  `test_hf_liveness.py`, gated RUN_HF_CHECK ALONE (needs only helm + network;
  decouples the C04-friction accidental LLAMA_SWAP_EVIDENCE coupling).
  `hf_check.py` KEPT verbatim (roster-liveness machinery, CR6 brief).
* `fixtures/scanned_synthetic.yaml` — sole consumer was the disjoint test
  (grep-proven: only reference in the retired file) before deletion.
* Env-gate inventory: 12 evidence skips -> 1 (RUN_HF_CHECK).

testlib prune — every symbol zero-consumer-grepped AFTER the file retirements
(keeper set = parity/schema/roster/hf_liveness/hf_check + lib): removed
`AUTOGEN_REPO/COMMIT/TARBALL_URL/AUTOGEN_IMAGE`, `FLEET_IMAGE`, `docker_ready`,
`ENTRYPOINT_FILE`, `pod_spec`, `container`, `init_container`, `env_map`,
`mount_paths`, `FIXTURES_DIR` (−70 lines). Kept (consumers re-grepped):
`is_echo_cmd`, `render_rc`, render/golden machinery, `cmd_tokens`/`model_tokens`
(byte-verified unchanged — the un-bent P2-cmd bar), matrix helpers, ALL frozen
tables, CR5 resolution machinery, `TESTS_DIR` (consumed by test_hf_liveness.py).

Evidence yaml re-balance (dropped-vs-kept, item-by-item):
DROPPED: prereq "containers/llama-swap-autogen rebuilt WITH entrypoint.sh (CA4)";
gpu_box "pod initContainer state (CA4 shape)", "entrypoint degrade log",
"scanned half content", "reloader coverage of the new ConfigMap".
REPLACED BY: one gpu_box line "declared-CM watch-config hot-reload observation"
(single-CM scope: kubelet sync ~1min -> -watch-config in-place reload, or reloader
auto-roll as coarse backstop; bad reload keeps old config — v262).
REWORDED: "merged config load" -> "config load + model count (single declared
file, CR6)" with POD-BOOT-IS-THE-FLEET-PROOF wording + operator `-validate`
demoted to a runbook step; "/v1/models completeness" expect gains the CR5
picker-vs-display-table check. ADDED: runbook line retiring the autogen
:main->:v<run> pinning obligation; registry cleanup is N/A, not cosmetic-pending
(CC2 measurement: the image was NEVER PUSHED — the containers path never
triggered a push build on main/dev, PR builds are build-only; the stale
"optional cleanup" line in the plan-folder C05.md is coord's to annotate).
KEPT VERBATIM: PR/version prereq, CA3 sweep prereq, ArgoCD health, echo
spot-proof, serve-smoke approval gate, gpu-ai config-level confirmation, q5/q6
routable-unpreloaded-set-less, REMOVED(13) + matrix-closure sweeps, machine-global
13+9, first-load measures, uppercase-MTP caveat, enlarged-picker note, rollback.

Carry digit-fixes applied this touch (next-test-touch convention): §7quater 159 ->
155; §7bis-D "17 approved IDs" -> 16.

FROZEN BARS (CR6 user-ruling restated): CC1 completion == CC2 completion ==
**0 failed / 119 passed / 1 skipped**. Arithmetic: passed 155 − wiring 32 +
reloader re-home 2 − image 6 = 119; skips 12 − image 4 − integration 8 + re-homed
HF keeper 1 = 1. Per-file recount: parity 34, schema 22 (20+2), roster 30,
CI-existing 33, hf_liveness 1S (120 collected). THE CC1 INVARIANT: the bar passes
against the UNMODIFIED source (autogen still wired at HEAD) — no surviving test
references it; CC2 then removes source against an already-green shrunk suite.
Gate bars: `RUN_HF_CHECK=1` alone => 1p WITHOUT docker/venv/LLAMA_SWAP_EVIDENCE;
direct `hf_check.py` => all refs OK exit 0. CC2 adds: declared-CM byte-equal ×3
renders, pod-delta removals-only, residual sweep clean.

Audit note (acceptance 5): zero assertion-scope change to KEPT surface —
test_config_parity.py and test_new_roster.py untouched by this session's round
(diff-verified); schema additions are the two re-homed guards only; every other
ledger line is a retirement or re-home.


## 7sexies. C01 boot-safety contract — macros.go port-rule simulation + amendments (test session, 2026-10-25)

Ticket: `.agents/plans/2026/2026-10-bug-llama-swap-echo-proxy-port/` — C01 is
executed ONLY by this ticket's agent-test session (immutable-tests rule, DECISIONS
conventions). Verified baseline on main @90e660569 (re-run this session,
helm v3.16.4 + app-template 5.0.1): **1 failed / 118 passed / 1 skipped** —
the single red is `test_render.py::test_gpu_ai_tools_container_enabled_with_token`
(renovate drift), matching the plan's verified baseline.

* **(N1) NEW `test_boot_safety.py` — invariant + echo pin (5 cases).**
  - `test_c01_port_rule_invariant[default|gpu|gpu-ai]`: deterministic offline
    python simulation of the deployed binary's `internal/config/macros.go`
    port rule (byte-identical v262–v266 — tarballs diffed this session) over
    the FULL rendered config of each leg: StripComments on cmd/cmdStop,
    **default-proxy injection**, mergeModelMacros (MODEL_ID first + global +
    entry-level overrides in place), substituteMacroList (reversed
    declaration order), then the `${PORT}` test on the EXPANDED strings
    (macros.go:182-184). Go stops at the first violator; the test enumerates
    EVERY violating id (plan requirement; diagnosability of a 24-entry
    crash-loop). This is the pre-merge boot proof that replaces the never-run
    docker `-validate` (plan "Acceptance caveat").
  - `test_c01_echo_entries_proxy_is_port_free[gpu|gpu-ai]` (the plan's
    "proxy-absent" leg, re-expressed — see FIDELITY NOTE): every echo-shaped
    entry (`testlib is_echo_cmd`) must carry a macro-EXPANDED proxy with NO
    `${PORT}`. This is the compensating leg of the N2 excision (an excision
    is never bare — §7quater P precedent), scoped to exactly the golden∩fresh
    echo set's superset (24 gpu echoes ⊇ the 3 golden survivors).

* **FIDELITY NOTE (plan impact — recorded for coord/user; the contract pins
  the PROPERTY, the plan owns the mechanism).** `macros.go:127-129`
  (byte-identical in ALL of v262–v266) injects `MODEL_CONFIG_DEFAULT_PROXY =
  "http://localhost:${PORT}"` (model_config.go:11) into every model WITHOUT a
  `proxy` key BEFORE the port rule — and upstream's own test
  `config_test.go:228` ("Proxy value required if no ${PORT} in cmd", present
  in v262 AND v266) proves a key-less model whose cmd lacks `${PORT}` fails
  with exactly the incident error. Consequences:
  - the planned C02 mechanism ("echo entries render WITHOUT a proxy key")
    leaves the config unloadable: key absent → default proxy injected →
    `${PORT}` in proxy, none in cmd → the same crash-loop. A simulation
    that skipped the injection would certify a still-broken box; the
    invariant (N1) includes the injection precisely so that cannot ship
    green.
  - the echo pin therefore asserts the binary-acceptable property — an
    explicit, post-expansion `${PORT}`-FREE proxy on every echo entry —
    instead of key absence, which is the one state the rule rejects
    unconditionally for a portless cmd. The literal choice (e.g.
    `proxy: "none"` — url.Parse-safe at load.go:188, runtime-inert:
    doStart runs the cmd first, so the fail-fast echo UX is preserved) is
    plan-owned; the test is satisfiable by any such choice and by no
    other state.
  - plan wording needing update to match (bars unchanged): C02 acceptance 4
    ("exactly 24 proxy lines removed" → 24 proxy lines REPLACED with an
    explicit `${PORT}`-free value) and the C02 note "Dropping proxy from
    echo entries also stops llama-swap allocating ports … matches
    pre-check intent" (allocation stops only via the explicit value —
    absence re-triggers the default).
  - DECISIONS should record the disproven assumption 3 (planned shape
    insufficient) alongside 1 and 2 when coord touches it.

* **(N2) `test_config_parity.py::test_c02_2_per_model_fields_deep_equal` —
  golden-proxy supersession carve.** OLD: every non-cmd key except display
  text (ttl/PROXY/aliases/capabilities/checkEndpoint/filters/env) deep-equal
  vs golden. NEW: for EXACTLY the entries whose fresh render is echo-shaped,
  `proxy` is excised from both sides; everything else is VERBATIM — every
  other field on every entry, the proxy deep-equal on LIVE entries, the P2
  cmd-token machinery (`cmd_tokens`/`model_tokens`), and the P3
  byte-identical-echo test (diff-audited: the sole hunks sit inside this one
  function; zero bytes changed elsewhere in the file). Scope at handoff: the
  3 golden survivors GPU_DISABLED_IDS ⊂ GPU_ECHO_IDS —
  qwen3.6-35b-a3b-bf16, qwen3.6-35b-a3b-1m, qwen3-vl-30b-a3b-bf16 — the only
  golden∩fresh entries where the golden pins `proxy: http://localhost:${PORT}`
  on an echo (the other 3 pre-replan golden echoes left with REMOVED_IDS;
  the gpu-ai golden has no echoes). This is the EXPLICIT RECORDED
  SUPERSESSION (DECISIONS falsified-assumption 2): the golden's echo proxy
  lines encode the pre-check binary's tolerance, not a validator-checked
  truth; the carve is compensated by the N1 echo pin, which asserts the
  post-expansion property on all 24 gpu echoes — a strict superset of the 3.
  The chunk's "fresh-side absent-assert leg RED in this loop on gpu" is
  allocated to the dedicated N1 pin instead: under that allocation the
  loop stays green at handoff (the carve is a no-op while fresh proxy ==
  golden proxy), which is the ONLY allocation consistent with the plan's
  handoff bar (3 reds, none named this test); same "red names the owning
  chunk" pattern as §7bis P5.

* **(N3) `test_render.py::test_gpu_ai_tools_container_enabled_with_token` —
  stale python tag.** OLD: `assert tools["image"] ==
  "python:3.12.15-slim-bookworm"` — out-dated by renovate bump dbaaadced
  (values carry `python:3.15.1-slim-bookworm`); the verified main-branch red.
  NEW: the assertion reads the chart's managed pin — `f"{repository}:{tag}"`
  from `values.yaml →
  app-template.controllers.llama-swap.containers.tools.image` — so a future
  renovate bump cannot re-out-date the test (DECISIONS 2026-10-25: renovate
  is the source of truth for managed tags; the test follows the chart, never
  the reverse). Intent unchanged: the tools sidecar uses the chart-pinned
  python image. Grep of the suite: this was the ONLY hardcoded image tag;
  NO test pins the main llama-swap image (grep-verified, as C03's chunk
  states), so C03's tag change cannot reopen a red.

RED/GREEN classification at handoff (verified by full-suite run, gates off):
  RED — all three implementation-missing, all naming C02, zero harness errors:
  - `invariant[default]` — 58 violators == CATALOG_IDS (the full-catalog
    default-disabled render: every entry an echo)
  - `invariant[gpu]` — 24 violators == GPU_ECHO_IDS exactly
  - `echo-pin[gpu]` — the same 24, enumerated
  GREEN:
  - `invariant[gpu-ai]` — 58 live: 56 composed cmds carry `${server-cmd}`
    whose value holds `--port ${PORT}`; whisper-large-v3 + qwen38-rana raw
    cmds carry literal `--port ${PORT}` (probed this session)
  - `echo-pin[gpu-ai]` — vacuous (no echo entries)
  - `deep-equal[gpu|gpu-ai]` — preservation (carve is a no-op at handoff)
  - `test_gpu_ai_tools_container_enabled_with_token` — amended (N3)
  - every other baseline green — zero collateral

Exact post-amendment arithmetic (plan invariants: verified baseline, zero
new skips, C02-done == 0 failures):
  baseline        1f / 118p / 1s          (120 collected; verified this session)
  + N1            +3 invariant, +2 echo-pin (F: invariant[default],
                                            invariant[gpu], echo-pin[gpu];
                                            P: invariant[gpu-ai], echo-pin[gpu-ai])
  + N3            baseline 1f → 1p
  handoff (C01)   **3f / 121p / 1s**      (125 collected — MATCHES THE PLAN)
  C02 done        the 3 reds flip         **0f / 124p / 1s** (== C02
                                            acceptance-1 bar, unchanged by
                                            the FIDELITY NOTE)

Goldens: `git diff -- charts/llama-swap/tests/golden` EMPTY (re-verified
this session). P3 byte-pin + P2 token machinery byte-identical (diff
audited). Files touched: `test_boot_safety.py` (NEW),
`llama_swap_testlib.py` (additions only — default-render helper + simulation;
148 insertions / 0 deletions), `test_config_parity.py` (N2),
`test_render.py` (N3). No source file touched; nothing under
`.agents/plans/`.

---

## 8. debug-flash-next-vulkan-oom — C01/C03/C04 contracts (test session, 2026-10-26)

Ticket: `.agents/plans/2026/2026-10-debug-flash-next-vulkan-oom` (branch
`debug-flash-next-vulkan-oom-openrouter-qwen3-8-flash`). C02 was SKIPPED by
the operator (debug-live, DECISIONS 2026-10-26) — no tests written for it.
Assertions encode the chunk acceptance criteria; RESEARCH.md informed
structure only (coord scope letter rule).

### 8.1 Files written

* `test_flashnext_regime.py` — C03 AC1/AC4 render contract + AC5 flag-audit
  evidence gate. Regime asserted on the EXPANDED cmd
  (`llama_swap_testlib.effective_cmd`, new helper: the macros.go-port
  `_expanded` pipeline reused from the §7sexies simulation) because chart
  composition may legitimately relocate placement under any macro name —
  the contract is the token stream llama-swap executes.
* `test_flashnext_blast_radius.py` — C03 AC2/AC3 vs the frozen pre-chunk
  baseline (§8.3): `${moe}` byte-frozen, macro-ADD-only policy with
  containment (a new macro may be referenced by flash-next cmds only), all
  non-flash-next models/matrix/hooks/scalars identical, gpu render identical
  with one documented exemption (§8.4), echo strings exact + macro-free.
* `test_c01_evidence.py` — C01 AC1-7 + the chunk's grep addenda as artifact
  validators over `EVIDENCE.md` (module-level gate: absent file = loud skip —
  TEST_SPEC §4 style, the artifact is ticket-internal and the C03-era CI must
  not red before wave 1 lands; once the file exists every check is HARD).
* `test_c04_verification.py` + `evidence/c04_verification_procedure.yaml` —
  the plan-Commands "command lists" artifact (readonly MCP/HTTP steps
  `run_by: agent-readonly`, pod/host exec `run_by: user` — repo grants no
  exec). Layer A audits the procedure's own completeness (four journal
  patterns exact, freeze-protocol flags, user-run attribution, no /sys
  writes, fingerprint contract, MTP disjunction, B conditional). Layer B
  validates the EVIDENCE.md post-fix record vs AC1-5 — skipped until the
  section exists (C04 is post-merge work).
* `llama_swap_testlib.py` — `effective_cmd`, `FLASHNEXT_FAMILY_IDS`,
  `baseline_raw/baseline_config`, and the `C04_FLASHNEXT_DRAFT` comment
  re-homed from "unconditional" to "gate-2 candidate" (supersession §8.2).
  Additions only; no frozen table moved.

### 8.2 Re-expression (ledger, per §7 style)

* `test_new_roster.py::test_c04_1_flashnext_mtp_draft_wired` — the ONLY
  existing test modified. Old contract (prior ticket DECISIONS: "in-repo MTP
  draft unconditional for the unsloth ladder", -hfd pinned on q3/q4) is
  superseded by this ticket DECISIONS 2026-10-26 "MTP is a two-gate path —
  off for the first load"; leaving the old asserts in place would make C03
  AC1 (no spec/draft first cut) and AC7 (suite passes) mutually
  unsatisfiable — the plan resolves the contradiction THROUGH the test
  session ("goldens/contracts move via the agent-test session"), so this is
  a RE-EXPRESSION, not a weakening: draft/-hfd/spec must now be ABSENT
  family-wide (q3/q4/q5/q6/orca — the orca rung's per-rung `spec:` is part
  of the same first cut), and the expert-offload leg is re-checked on the
  expanded stream (macro-name-agnostic) instead of the raw
  `${moe}`/`${fn-moe}` token set. Function name kept for cross-ticket grep
  continuity; docstring carries the provenance. `C04_FLASHNEXT_DRAFT` stays
  as the gate-2 sidecar ref.
* 2026-10-26 GATE-2 FOLLOW-ON to the entry above (operator GO per DECISIONS;
  chart commit eb0a0cf92 — the flip this entry anticipated): both absence
  contracts re-expressed back to the WIRED shape, read against the exact
  re-added render. `test_c04_1_flashnext_mtp_draft_wired` now pins `-hfd`
  == `C04_FLASHNEXT_DRAFT` + `--spec-type draft-mtp` +
  `--spec-draft-n-max 2` on q3/q4/q5/q6, spec ALONE on orca-q6 (embedded-MTP
  expectation kept; what resolves at runtime stays deliberately unasserted);
  the expert-offload clause is unchanged.
  `test_flashnext_regime.py::test_c03_ac1_first_cut_has_no_mtp_draft_or_spec`
  becomes `test_c04_gate2_mtp_draft_spec_readded` (same 5-way parametrize,
  same expanded-stream read), adding the `--spec-draft-p-min` ABSENCE pin —
  gate 2 restored the exact lines C03 removed (EVIDENCE.md §13.7), which
  carry no p-min. Renamed rather than kept under a wrong-label name; the
  first-cut window stays documented here and in §8.5, and git history keeps
  the old name greppable. Blast-radius contracts are untouched — the gate-2
  diff lies inside `FLASHNEXT_FAMILY_IDS` and the `, MTP` display marker
  returns to the §8.4-exempted shape (both verified green by dev's render
  audit at eb0a0cf92).

### 8.3 Baseline capture (the "approved pre-chunk table", plan Commands)

`tests/evidence/flashnext-pre-chunk-baseline/{gpu,gpu-ai}.config.yaml` —
verbatim ConfigMap `config.yaml` DATA strings captured 2026-10-26 at commit
`561d0559e`, CLEAN TREE (no ticket edits existed; C02 skipped means the
service layer carries no containment), helm **v3.16.4** + app-template
5.0.1, via the harness extract-and-render path; round-trip byte-identical
verified at capture (PROVENANCE.md). Why not the 2026-10-22 goldens: they
predate the flash-next/ornith catalog, so golden-era parity cannot pin the
surface C03 must preserve; goldens themselves are UNTOUCHED
(`git diff -- charts/llama-swap/tests/golden` empty).

### 8.4 Documented interpretations (contract preserved)

Satisfiability self-test: both artifact-validator modules take an optional
`FLASHNEXT_EVIDENCE=<path>` override; run against a synthetic fully-compliant
fixture (/tmp, outside the repo) all 22 checks pass, and they correctly red on
a fixture missing the tensor-name proof — the validators are satisfiable, not
permanently-red, and negative-direction discrimination holds.

* AC1 "contains no `--load-mode none`" read STRICTLY: a rightmost-wins
  shadow (`none` still in the stream, `mmap` after it) FAILS — the pinned
  dry-load path must be gone from the expanded stream, not outranked. The
  pair form `--load-mode X` and the `--load-mode=X` form are both parsed.
* AC3 "gpu byte-identical": enforced structurally on the parsed config +
  EXACTLY on every cmd string, with one exemption — the derived display
  fields (`name`/`description`) of the five gpu-echoed flash-next ids. The
  `, MTP` name marker derives from family draft/spec presence, so C03's
  sanctioned removal legitimately re-composes those two strings on gpu too.
  Same display-excision lineage as ratified amendment P (§7); every other
  byte, echo cmd strings included, is strict.
* AC4 (C02-skipped branch): the chunk's "un-disable q3" step is vacuous; the
  durable check is that NO flash-next id gains a `disabled:` stub and both
  families keep `enabled: true` in the gpu-ai `config` layer.
* `--no-host` is NOT asserted either way (C03: "evaluate, default OFF ...
  decision + reason in the PR/DECISIONS" — a reasoned add is a recorded
  outcome, not a contract violation).

### 8.5 Red/green at write time (helm on PATH, gates off)

Baseline this session pre-edit: **124 passed / 1 skipped / 0 failed** (green
HEAD preserved — nothing existing was weakened except the §8.2 re-expression,
which flips red by design).

Handoff state: **16 failed / 142 passed / 8 skipped** (166 collected).

* RED — 16, all naming the missing C03 regime (implementation-missing, none
  is an error): `regime load_mode[5]` (stream carries `--load-mode none`),
  `fit_off[5]` (flag absent), `first_cut_no_mtp[5]` (-hfd/spec present),
  roster `flashnext_mtp_draft_wired[1]` (re-expressed, §8.2).
  Dev flips all 16 by landing branch A; review re-runs.
* GREEN — new passes 19: regime ×7 (the offload-leg param ×5 already hold
  under ${moe}, q3 rung specifics, the YAML-only enablement audit),
  blast-radius ×5 (equal today BY CONSTRUCTION — they turn red only when
  C03/C04 steps outside the family zone), C04 procedure self-audit ×7
  (hard pre-flight contract). Prior suite: 123 passed (the 124-head minus
  the re-expressed roster pin, red by design) — nothing existing was
  otherwise weakened.
* SKIPPED — 8: prior §7sexies gate (1), new C01 artifact gate (1 module),
  C04 post-fix record gates (5), RUN_FLAG_AUDIT (1). RUN_FLAG_AUDIT=1 is the
  plan-Commands b11810 flag-existence audit — C03 dev must run it BEFORE
  using the flags (AC5: absent flag = hard chunk fail).
* HELMLESS degradation verified: with `helm` off PATH the 27 new render
  tests skip loudly ("helm binary not on PATH") and the YAML-only enablement
  test still RUNS (green) — a clearly-reported skip, never a false pass.

STEADY STATE after the gate-2 contract re-expression (§8.2 follow-on),
measured 2026-10-26 with helm v3.16.4 on PATH (/tmp/opencode/bin,
app-template 5.0.1 vendored): **173 passed / 0 failed / 2 skipped**; the two
skips are the opt-in network evidence gates (RUN_FLAG_AUDIT, RUN_HF_CHECK —
reasons shown by -rs). Armed re-runs both pass: RUN_FLAG_AUDIT=1 => 174/0/1,
RUN_HF_CHECK=1 => liveness 1 passed (the re-added -hfd sidecar ref resolves
live). History preserved: the 16 write-time REDs went green with C03 dev
(5ea66f17d: 168/0/7), then the gate-2 re-add eb0a0cf92 flipped the 5×
first-cut absence + 1× roster re-expression red BY DESIGN (6 failed / 167
passed / 2 skipped, dev stage-2 run) — the §8.2 follow-on re-greened them
against the wired shape. The 5 C04 post-fix validators now run HARD (the
EVIDENCE.md §13 section they gate on has landed).

### 8.6 Trace: acceptance criteria -> tests (this ticket)

* C01-1 -> evidence `ac1_buffer_split_fingerprint_or_absent_statement`
* C01-2 -> evidence `ac2_gtt_budget_measured`, `ac2_required_vs_budget_verdict`
* C01-3 -> evidence `ac3_lockup_timeout_recorded_no_change`
* C01-4 -> evidence `ac4_ik_presence_verdict`
* C01-5 -> evidence `ac5_tensor_name_dump_verdicts`, `ac5_mtp_hc_layout_verdict_exact_tensor_name`
* C01-6 -> evidence `ac6_pod_mesa_version`
* C01-7 -> evidence `ac7_sources_timestamps_and_user_run_attribution`
* C01 tasks 17-19 -> evidence `task_timeline_and_comparison_and_host_snapshot`
* C03-1 -> regime `ac1_load_mode_mmap_and_never_none`[5], `ac1_fit_off_present`[5],
  `ac1_first_cut_has_no_mtp_draft_or_spec`[5] (superseded post-gate-2 by
  `test_c04_gate2_mtp_draft_spec_readded`[5], §8.2), `ac1_ngl99_and_expert_offload_leg`[5],
  `ac1_q3_rung_specifics` (+ roster re-expression §8.2, gate-2 follow-on)
* C03-2/3 -> blast `ac2_moe_macro_byte_frozen`, `ac2_non_flashnext_models_identical_gpu_ai`,
  `ac2_matrix_hooks_scalars_identical`, `ac3_gpu_render_preserved`,
  `ac3_gpu_flashnext_echoes_stay_macro_free`
* C03-4 -> regime `ac4_service_layer_carries_no_flash_next_disable`
* C03-5 -> regime `ac5_flags_exist_in_b11810` (RUN_FLAG_AUDIT)
* C03-6 -> blast policy notes (B/C1 outcomes are DECISIONS/coord-owned; a
  C1 rung ADDITION deliberately reds `ac2_non_flashnext_models_identical_gpu_ai`
  and is re-baselined via the test session, never patched in dev/review)
* C03-7 -> the whole suite + goldens untouched (§8.3)
* C04-1..5 -> procedure A-layer ×7 (hard now) + post-fix B-layer validators ×5
  (gated) — the recorded-attempt half is exactly "review re-runs criteria 1-5
  read-only against recorded artifacts"

## 9. cf-86 feat-more-strata-models — C01..C06 contracts (test session, 2026-10-29/30)

Ticket: `.agents/plans/2026/2026-10-cf-86-feat-more-strata-models` (branch
`cf-86-feat-more-strata-models`). Two ablated Strata arenas (C01 SC117
abliterated IQ3_XXS, C02 gated orcarouter IQ3_XXS), two llama.cpp heretic
rungs (C03 flash-next Q4_K_M, C04 27B Q4_K_M-MTP), the provider catalog
(C05) and the FINAL Shape-A-tweak Strata Q4 arena (C06). Frozen ids/files come
from DECISIONS "Renumap + final-shape decisions" + the C06 FINAL pin block;
the peers evidence and every golden/frozen table are test-writer property —
dev edits surfaces, never these files.

### 9.1 Files written

* `test_strata_abliterated_rung.py` (C01) — arena + residency-contract
  equality with the primary, serve-flag surface ⊆ {--profile,--host,--port},
  matrix ⊇ {p,s,c} with the no-two-arenas-per-combo law, profile ConfigMap
  key set == the profiles the served arenas name, run-config shape
  (`model_name: qwen3.8-flash-next-abliterated-iq3_xxs`, `api_key "none"`,
  `user_args []`, exe/cwd/backend identity = primary's), envelope equality
  with the primary (#1601 pair + conversation-cache arms), Strata-data path
  SHAPE + distinctness from the IQ3_S pair, node-bleed flag absence
  (--ple-io/--batch/--layer-split/--prompt-cache/--vision), strip-list arm,
  keyless-serve guard, peers-wave equality.
* `test_strata_orca_rung.py` (C02) — arena + contract, inner alias
  `qwen3.8-flash-next-orca` unique across model aliases AND profile
  `swappabel_alias` and never equal to the outer `…-orca-q6`, matrix `o` +
  alternation, four-profile ConfigMap + IQ3_XXS-orca shape with the primary's
  memory declaration verbatim, pack-path shape/distinctness, **token-placement
  law** (`HF_TOKEN` via `secretKeyRef: hf-token` on the model-fetch init — and
  ONLY there; serve path/inner `apiKeys`/every profile stays keyless),
  manual-pack invariants (`.pack-orca` marker named, `fail()` helper kept, no
  `rm -rf` of Strata-data), peers four-id wave.
* `test_heretic_rungs_flashnext.py` (C03) — exact expansion id
  `qwen3.8-flash-next-heretic-q4` (no sibling variant), mmap-regime legs
  compared against the DONOR's rendered legs (`-ngl 99`, the byte-exact `-ot`
  string, `--load-mode mmap`, `--fit off`) rather than restated, 262144 only,
  gate-verified `-hf`, draft-mtp n-max 2 (the pack carries MTP), no preload and
  no services models-layer override, `fnher` in `solo` only, the two-mmap-
  rungs-never-co-load law, gpu echo macro-free, chart-default render family-
  off, RUN_HF_CHECK-armed liveness for BOTH cf-86 refs in one network pass.
* `test_heretic_rungs_27b.py` (C04) — exact id `qwen38-heretic`, dense regime
  (-ngl 999 / --load-mode none / -np 1, compared against sibling `qwen38-ara`)
  with the MoE/mmap legs asserted ABSENT (the regime-difference proof the chunk
  demands), `-c 262144`, gate-verified `-hf`, embedded-MTP (no `-hfd` draft)
  with draft-mtp n-max 2, ttl 300, `q38her` in `main` only + never-two-dense-
  per-combo, no preload / no models-layer entry, gpu echo, no second raw-cmd
  escape hatch.
* `test_catalog_contract.py` (C05) — a comment-respecting JSONC loader (URLs
  carry `//`), presence+shape (modelID==key, `limit.context` 262144,
  `capabilities.tools: true`, no invented `limit.output`) for the cf-86 new
  ids; the hygiene half read from the RENDER (enabled `ornith-1.5-122b-*` +
  `qwen3.8-flash-next-orca-q6` + `qwen3.6-35b-a3b-q6`), the card's already-
  served asks verified, the **no-phantom arm** (catalog key ⊆ render models ∪
  render aliases ∪ peers-routed arenas ∪ `:tags`/`:caption` workload aliases —
  the allow-list is explicit so review counts it), the ruled 13 never return,
  trio grep (chart+service+catalog) per new id, provider settings/
  `default_agent: plan` byte-stable, the Q6-default absence guard (§9.4), and
  the ornith Shape-B absence-arm.
* `test_strata_q4_rung.py` (C06, pin block re-rendered at the executed
  2026-11-01 on-target gate) — arena + contract + five-way alternation
  (no combo with two arenas, all five reachable), the pin block verbatim
  (`--conversation-cache-mib 16384`, `…-slots 16`,
  `--memory-limit-mib 103680`),
  UD-Q4_K_XL path markers (shape + "Q4" class marker, names never guessed),
  negative pins (--slot-save-path / --layer-split / --prompt-cache 0 / --ple-io
  absent — the session flag was refused by the HIP engine at first boot and the
  dir mkdir stays as the init's own bookkeeping), four earlier profiles
  byte-unchanged with IQ3_S
  keeping 92160, the 108Gi↔103680 lockstep (requests stay 64Gi, grace stays
  420), peers five-id final order, init `q4` token + `STRATA_MODEL_Q4:
  unsloth/UD-Q4_K_XL` + idempotent `mkdir -p /models/strata/sessions`, and no
  new Secret consumer (unsloth ungated).
* `evidence/strata-profiles-pre-cf86/{strata-iq3_s.json,
  strata-strix-iq3_s.json}` + `PROVENANCE.md` — the pre-cf-86 run-config
  captures the "existing profiles byte-unchanged" arms compare against
  (branch tip `4f7126689`, parsed-JSON equality: helm re-wrap is not behavior).
  The primary's era MOVED once since: `evidence/strata-profiles-t03-repin/`
  (era 2, owner ruling U13, 2026-11-01 prompt-chunk re-pin) — its single-key
  delta is guarded by `test_t03_primary_fixture_era_delta_is_only_the_prefill_line`.
* `evidence/strata-peers-expected.yaml` — re-authored with `models_states`:
  the wave table (2→3→4→5 ordered peer lists) that keeps the SAME immutable
  suite correct between chunks. `models_allowed` stays the C06-final five.
* `strata_testlib.py` — cf-86 constants (ABL/ORCA/Q4 ids, profile files,
  `INNER_MATRIX_VARS`, `ORCA_PACK_MARKER`, the Q4 envelope + negative-pin
  tuple) plus `strata_peers_evidence`/`expected_strata_peers` (the wave law,
  validated on load), `INNER_PROFILE_FILES`/`expected_profile_files`/
  `profile_files`/`profile_file_of`, and `serve_path_secret_hits` (the
  keyless law scoped to the serve path, §9.2). Additions only.
* `llama_swap_testlib.py` — `CF86_NEW_IDS`/`CF86_NEW_FAMILY`/`CF86_HF_REFS`
  (the two refs verified against the live HF API by this session) /
  `CF86_MATRIX_VARS` (letter→id) / `CF86_SET_ADDITIONS` /
  `CF86_MOE_OFFLOAD_LEG`, and the frozen roster tables grown by exactly the
  two new ids (CATALOG 58→60, GPU_ECHO 24→26, GPUAI_LOCAL 20→22 — partition
  60 = gpu 34+26 / gpu-ai 60+0).

### 9.2 Amendments to existing files (never weaken; re-expression ledger)

Author-side validation faults found by the C01 dev round (and the mechanical
repairs applied to them, incl. the latent C02/C06 twins) are ledgered in §9.6;
the C02 test round's additive pack arms and its one author-fault repair
(`test_c02_peers_carries_the_orca_arena_once` unpack) are in §9.7.

* `test_config_parity.py::test_repl_tables_match_frozen_decisions` — the
  frozen-table identity is now golden-union − REMOVED + `CF86_NEW_IDS` (the
  two rungs postdate the byte-untouched goldens, which stay byte-untouched)
  and the partition assertion moves to 34+26. New arm: a cf-86 id may not
  predate the goldens.
* `test_config_parity.py::_assert_strata_peers` and
  `test_flashnext_blast_radius.py::_cf77_peers_carved` and
  `test_strata_wiring.py` peers arms — subset-of-final semantics replaced by
  exact ordered equality against a sanctioned `models_states` wave (a subset
  of the five would let a phantom or a dropped `strix` through).
* `test_strata_wiring.py::test_c03_extract_and_render_yields_on_shape_keyless`
  and the outer-shadow/preload arms — pinned pair {primary,strix} → the wave
  law / `S.INNER_IDS` (five arenas), so the guards cover C01/C02/C06 without
  being re-written per chunk.
* `test_flashnext_blast_radius.py` — cf-86 delta allowances: the gpu-ai model
  additions must be exactly `CF86_NEW_IDS` (each live, not echo), the gpu
  roster may gain exactly those two as fail-fast echoes, and `matrix` moves
  from byte-equality to `_cf86_matrix_violations`: baseline vars byte-equal,
  new vars ⊆ the pinned letters with pinned ids, no baseline DNF combo lost,
  and every NEW combo must actually pair a cf-86 rung (a re-pairing of
  existing rungs changes co-residency for models this ticket does not own).
  Everything else in that file stays strict.
* `test_strata_render.py::test_c01_memory_cgroup_and_engine_cap` — the 96Gi
  pin becomes the sanctioned PAIR set {96Gi ↔ 92160, q4 pair ↔ q4 cap —
  100Gi ↔ 95232 at C06, re-pinned 108Gi ↔ 103680 at the executed 2026-11-01
  on-target gate; both legs live in `strata_testlib` constants} with an
  explicit lockstep assertion (C06 raises both legs together; either leg
  alone is what #1601 exists to prevent). The exact final pair is pinned
  again in `test_strata_q4_rung.py`.
* C01's "no HF_TOKEN/secretKeyRef anywhere in the strata pod chain" is
  re-expressed as two arms, not relaxed: the SERVE path (containers, inner
  config, profiles) is keyless unconditionally (`serve_path_secret_hits`),
  and while the orca arena is unserved the init chain must be token-free too.
  From C02 on, `test_strata_orca_rung.py` owns the R-d download-only
  exception and pins its placement. Contract preserved; scope made explicit.
* Model-dir/pack dir NAMES are not pinned (C01/C02/C06 gates parameterize
  them: "never guessed"). The executable part is path SHAPE (under
  `/models/strata/Strata-data/`, Q4-class marker) + distinctness from the
  IQ3_S primary's files — an arena pointing at another arena's weights is the
  failure those arms catch.

### 9.3 Red/green at write time (helm on PATH, gates off) — superseded by §9.6

`python3 -m pytest charts/llama-swap/tests -q` → **59 failed, 274 passed,
3 skipped** (baseline before this session's work: 264 passed / 2 skipped — no
previously green test was weakened).

RED (implementation-missing; each message names its chunk/id): C01 7,
C02 8, C03 6, C04 7, C06 7, C05 13 (5 new-id presence + 5 trio greps +
hygiene + no-phantom + removed-13), and 11 from pre-existing files that the
frozen-table growth turns red by design: `test_config_parity`
model-id-sets/echo-shape/CR5-display ×8, `test_new_roster` roster-exactness
×2, `test_config_schema` families-composition audit ×1 — all clear when
C03/C04 land the rungs (AC3 "roster/schema approved-ID tables").

GREEN (preservation, must stay green): pre-cf-86 profile deep-equality (C01/
C02/C06), serve-path keyless (C01/C02/C06), inner-config strip list, profile/
arena agreement, peers-wave law at the current two-arena state, matrix no-co-
load laws, chart-default family-off, gpu echo macro-free, no-preload and no-
models-layer arms, catalog card-ask greps (27B Q4/Q6, flash-next Q4 at
262144 — already served today), provider-settings stability, the Q6-default
absence guard and the ornith Shape-B absence arm.

ARMED evidence (run by this session, not in the default suite):
`RUN_HF_CHECK=1 pytest test_heretic_rungs_flashnext.py::test_c03_hf_pack_
resolves_live` → passed (both cf-86 refs resolve through the loader mirror:
`spiritfather/Qwen3.8-Flash-Next-heretic-2-GGUF:Q4_K_M`,
`0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF:Q4_K_M-mtp`);
`RUN_HF_CHECK=1 pytest test_hf_liveness.py` → passed (no existing ref moved).

### 9.4 Conditionals NOT executed

* C05's Q4-default routing flip (U6): no user approval recorded, so the arm
  is a non-asserted conditional (§5.5 lineage). Its executable half is the
  absence guard: the pipeline-models combination bullet and the gpu-ai
  favorites row must still route to `gpu-ai/qwen3.8-flash-next-strata`. If
  the user rules the flip in, the re-pin of `tests/pipeline-models/surface.sh`
  + `tests/agent-board-coord/rulesync-surface.sh` + `rulesync generate` is a
  test-session step — those two scripts were not touched or run by this
  session.
* C06's UD-IQ4_XS fallback (conv 32768 / 108Gi / 102400) is deliberately NOT
  a second passing shape: it triggers only from the on-target HIP session
  save/restore gate, and the revert is a test-session re-pin with the
  DECISIONS citation.
* On-target human gates stay out of the suite (never agent commands): the
  `strata serve --plan` PLE-mmap confirmation, the models-PVC capacity spot
  check, the first HIP save/restore round-trip, and the `--pack`/native path
  existence on the claim.

### 9.5 Trace: acceptance criteria -> tests

* C01-2/-3/-4/-5/-6 -> `test_strata_abliterated_rung.py` (entry/matrix,
  profile+envelope, strip list, keyless, peers wave) +
  `evidence/strata-peers-expected.yaml` states.
* C02-2/-3/-4/-5/-6 -> `test_strata_orca_rung.py` (arena/alias/matrix/
  profiles, token placement both directions, pack-step invariants, peers).
* C03-1/-2/-3/-4 -> `test_heretic_rungs_flashnext.py` (id/legs/-hf/MTP,
  fnher-solo-only, mmap co-load law, gpu echo + chart-default off); C03-5 ->
  the armed liveness arm.
* C04-1/-2/-3/-4 -> `test_heretic_rungs_27b.py` (id/regime-difference proof/
  -hf/embedded MTP/ttl, q38her-main-only + dense co-load law, no preload or
  models-layer entry, gpu echo, rana escape hatch intact).
* C05-1/-2/-3/-5 -> `test_catalog_contract.py` (presence+shape, no-phantom +
  removed-13, card-ask greps, trio grep + provider stability); C05-4 ->
  §9.4 conditional guard.
* C06-1/-2/-3/-4/-5/-6 -> `test_strata_q4_rung.py` (arena + five-way
  alternation, FINAL pins + negative pins, lockstep + grace + requests, init
  token/dir/no-new-secret, peers five-id) + `test_catalog_contract.py`
  (q4 entry via the C05 presence list, no-phantom, ornith absence-arm).

### 9.6 Coord-ordered validation repair (C01 dev round 1, 2026-10-30)

C01 dev round 1 returned NEEDS_INFO(validation_at_fault): the implementation
was complete and render-verified, two §9 arms were author-side faults. Both
verified against the pinned-checkout vocabulary before editing — mechanical
(ACs and intent unchanged), so the test session repaired them rather than
re-opening the chunk.

Faults + resolutions:

* `arenas = set(S.INNER_MATRIX_VARS)` collects the matrix LETTERS while
  `strata_testlib.matrix_expansions` returns combos of resolved MODEL IDs →
  the no-co-load arm was vacuous and the reachability arm unsatisfiable for
  any render. Fixed to `set(S.INNER_MATRIX_VARS.values())` in
  `test_strata_abliterated_rung.py`, and in the latent twins
  `test_strata_orca_rung.py` / `test_strata_q4_rung.py` (those files were red
  for other reasons, so the fault was invisible until C02/C06).
* `--tokenizer` is not an engine arg. The run-config vocabulary
  (setup.py@v0.2.7 `SETUP_KEYS`) and both serving profiles spell `tokenizer`
  as a TOP-LEVEL profile key beside `args`, resolving to the tokenizer
  DIRECTORY inside each pack. Re-expressed in C01 + the C02 twin as: the
  profile-level `tokenizer` exists, is under `/models/strata/Strata-data/`,
  appears in NO engine arg, and differs from the IQ3_S primary's — same
  resolution law, now pinned on the right surface.
* Proactive same-class latent fix (no dev round needed yet): the inner alias
  surface is the profile's `aliases` LIST (the shipped primary/strix pair both
  declare the family alias `qwen3.8-flash-next`; there is no `swappabel_alias`
  key in this chart). `test_c02_inner_alias_unique_and_not_the_outer_orca_id`
  now reads model-level and profile-level `aliases` and pins per-key
  uniqueness of the FROZEN alias (one route key → one arena) plus the ≠
  outer-`…-orca-q6` law; global alias uniqueness is NOT the shipped shape and
  was never the chunk's intent.
* Coverage gaps closed in the same pass (additive, AC-backed):
  `test_c01_inner_alias_is_frozen_and_does_not_shadow_the_family` pins the
  frozen alias `qwen3.8-flash-next-abliterated` present on the new arena and
  `qwen3.8-flash-next` NOT claimed by it (chunk C01 task 2 — the two serving
  arenas already share that key);
  `test_c01_init_env_stages_the_abliterated_set` pins AC6's other half — the
  model-fetch init renders `STRATA_QUANTS` carrying `abl` and a non-empty
  `STRATA_MODEL_ABL`, both as literal scalars (no `valueFrom`), so an arena
  that routes but never stages its pack cannot pass C01.

Post-repair posture (helm on PATH, gates off, dev's C01 implementation in the
tree UNCOMMITTED): `python3 -m pytest charts/llama-swap/tests -q` → **52
failed, 283 passed, 3 skipped** (was 59/274/3). `test_strata_abliterated_rung.py`
is fully green (14 passed, including the two new arms) and exactly the 7 C01
reds §9.3 listed are gone; the residual 52 are the §9.3 designed pendings
unchanged — C02 8, C03 6, C04 7, C05 13, C06 7 = 41 new-file reds, plus the
11 frozen-table-growth reds (`test_config_parity` ×8, `test_new_roster` ×2,
`test_config_schema` ×1) that clear when C03/C04 land the rungs. No
previously green test moved (test total 336 → 338 = the two added arms; skips
unchanged at 3); the repaired C02/C06 reds now fail with their designed
"chunk not landed" messages instead of harness-shaped ones;
`RUN_HF_CHECK=1` arms still pass; `npx aislop ci --changes` clean
(0 errors / 0 warnings).

### 9.7 C02 test round — pack-script arms (C01 review deferral, 2026-10-30)

C01 reached APPROVED (r2, f0b29ccc7) with one deferred item: no suite arm pinned
the manual-pack script's invariants — downloader mechanism, byte pins, marker
ordering. C02 stages its 85.20 GB gated pack through that same init and the same
downloader, so a regression there is C02 acceptance. Six additive arms landed in
`test_strata_orca_rung.py`; no existing arm was touched.

Pinned literals, read 2026-10-30 with no credential in the request:

| object | bytes | source |
| --- | --- | --- |
| SC117 …-abliterated IQ3_XXS shard 1 / 2 | 47342144896 / 28800138432 | `/api/models/…/tree/main/IQ3_XXS` → 200 |
| orcarouter …-Uncensored IQ3_XXS shard 1 / 2 | 44637691008 / 40564977024 | `/api/models/…/tree/main` → 200 (sum 85202668032 = RESEARCH [S23]'s 85.20 GB) |

Measured with the same anonymous requests: the orcarouter **tree metadata** is
public, while `resolve/main` on the shard answers **401 + `WWW-Authenticate:
Bearer`** (repo `gated: "auto"`) — that is the fact AC3's download-only token
rests on, and SC117's equivalent answers 206 with a Range header (why C01 stays
keyless). C02 dev: the gate is on the bytes, not the listing.

New arms (`test_strata_orca_rung.py`, law → posture before C02 dev):

* `test_c02_downloader_reuses_the_venv_urllib_path_not_a_shell_client` — no
  `curl`/`wget`/`aria2c`/`axel` invocation on any executable script line (the
  rationale comments name curl to forbid it, hence the comment-stripped scan),
  and the fetch stays `$SRC/.venv/bin/python` + stdlib `urllib.request` — the
  mechanism C01 review finding 1 forced. GREEN today.
* `test_c02_abliterated_stage_keeps_the_byte_pins_the_orca_stage_copies` — both
  SC117 literals present and every `resolve/main` invocation carries a ≥8-digit
  byte pin. GREEN today; it is the shape C02 must copy, so dropping a pin is
  caught even if only the C01 half is edited.
* `test_c02_reuse_source_marks_the_pack_only_after_it_builds` — C01's
  `.setup-$TOK` marker sits behind a `-f` skip guard and is `touch`ed only after
  `abl_pack` returns (variable name derived from the assignment, so a rename
  cannot false-fail it). GREEN today; it pins the pattern C02 copies.
* `test_c02_orca_stage_pins_the_orcarouter_byte_sizes` — the init names
  `orcarouter/Qwen3.8-Flash-Next-Uncensored-GGUF` and pins both IQ3_XXS sizes on
  the invocation lines. RED until C02 lands (designed pending).
* `test_c02_orca_marker_is_touched_only_after_the_pack_completes` — the chunk's
  `/models/strata/.pack-orca` marker (or a variable assigned to it) needs a `-f`
  skip guard, a `touch`, and the touch must follow the byte-pinned downloads in
  script order — a marker written early would make a partial 85 GB pack
  permanent. RED until C02 lands.
* `test_c02_pack_pins_still_match_the_live_hf_trees` (`RUN_HF_CHECK=1`, skipped
  by default) — re-reads both trees anonymously and asserts the literals still
  match, plus the 401-on-`resolve/main` gating fact. It deliberately never reads
  `HF_TOKEN`: an arm that sent the token could not tell a public repo from a
  gated one.

Also repaired in this pass (author fault, §9.6 class): `test_c02_peers_carries_
the_orca_arena_once` did `docs, _raw = _service_docs()`, but the local wrapper
already indexes `[0]`, so the arm died on `ValueError: too many values to
unpack` and was counted among C02's designed reds for the wrong reason. Now
`docs = _service_docs()`; it fails with its designed "C02 not landed" message.
No other file carries that mistake (grep over the suite).

Deliberately NOT pinned: C01's two r2 nits — read the declared total
(`Content-Range`/`Content-Length`) and exit before re-downloading on a pin
mismatch, and size-check the `[ -s … ]` skip arm. Both are laws over
already-APPROVED C01 code; pinning them now would put an approved chunk in the
red and reopen it. If coord wants them, they are a C01-scoped follow-up change
that C02's reuse benefits from — not C02 acceptance.

Post-repair posture (helm on PATH, gates off): `python3 -m pytest
charts/llama-swap/tests -q` → **54 failed, 286 passed, 4 skipped** (was
52/283/3; 338 → 344 collected = the six new arms). `test_strata_orca_rung.py` =
10 failed / 5 passed / 1 skipped, i.e. its designed reds 8 → 10 by exactly the
two orca-specific arms; `test_strata_abliterated_rung.py` still 14/14; every
other file's red count is unchanged (catalog 13, parity 8, q4 7, heretic-27B 7,
heretic-fn 6, new_roster 2, schema 1). Skips 3 → 4 = the new `RUN_HF_CHECK`
arm. Armed pass: `RUN_HF_CHECK=1 pytest test_strata_orca_rung.py::
test_c02_pack_pins_still_match_the_live_hf_trees test_hf_liveness.py …
test_c03_hf_pack_resolves_live` → 3 passed. `npx aislop ci --changes` clean.

### 9.8 C03 test-repair round — four routed arms + the OFF-fixture cadence (2026-10-30)

C03 dev round 1 cleared its 6 designed reds (44/296/4 → 42/298/4) and routed
four previously-green arms back as authorship faults. All four verified against
primary sources first; all four MECHANICAL — no AC in `chunks/C03.md` weakened,
re-expressed or dropped, so the test session repaired them rather than
re-opening the chunk. Dev touched no test file.

Adjudication (claim → verification → ruling):

1. `test_c03_chart_default_render_has_no_heretic_rung` — UNSATISFIABLE as
   written, confirmed from the chart's own established law: CR1.4/P5 renders
   EVERY catalog id in EVERY render as the id-prefixed fail-fast echo
   (`test_boot_safety.py` documents the bare render as entirely echo entries,
   and this file's gpu-echo positive arm requires echo existence). Absence is
   not the chart's mechanism for "not enabled". Re-expressed as
   `test_c03_chart_default_render_keeps_the_rung_echo_only`: entry present,
   `is_echo_cmd`, id-prefixed, macro- and flag-free. Same intent (no servable
   process chart-side), executable shape.
2. `test_c03_ac2_matrix_hooks_scalars_identical` — real author fault:
   `_cf77_peers_carved` demanded `others == {models, macros, peers}`, so the
   sanctioned cf-86 `matrix` key disabled the peers carve-out and guaranteed
   red for ANY sanctioned matrix growth. Fix: `matrix` joins the carve only
   while `_cf86_matrix_violations(base, cur) == []`, so the peers wave and the
   matrix wave stay ONE change and any matrix edit outside the pinned additive
   shape still refuses the carve and goes red together with it. Negative cases
   verified live: wrong letter value, unpinned letter, rewritten `sets` — all
   three still refuse the carve and name the violation.
3. `test_c03_ac3_gpu_render_preserved` — same class, gpu side. Verified diff is
   exactly `matrix.vars` + `fnher` with every set expansion identical. New
   shared helper `llama_swap_testlib.cf86_matrix_growth_violations` confines the
   allowance: existing vars byte-equal, additions only the pinned
   `CF86_MATRIX_VARS` letters at their pinned ids, and every set's DNF
   EXPANSION unchanged (expansions, not expressions — helm re-wrapping cannot
   hide a pairing change). The gpu set expressions never grow: only the gpu-ai
   overlay puts a new letter into a set, so co-residency must not move
   anywhere else.
4. `test_c01_off_render_byte_identical_to_baseline` — legit catalog growth, and
   the sanctioned PROVENANCE route (test-session re-capture) taken. Because
   C04 grows the default render again, the file now splits the gate: the new
   chunk-independent structural arm
   `test_c01_off_render_changed_only_by_sanctioned_catalog_growth` pins what may
   move — object set identical, every non-config object byte-identical, config
   identical outside `models`/`matrix`, gained ids ⊆ `CF86_NEW_IDS` arriving as
   id-prefixed echoes, existing entries frozen, matrix confined by the same
   helper — and the byte arm stays pinned to the fixture. **Cadence (authorship
   call, recorded in PROVENANCE.md):** the test session re-captures the fixture
   in the LANDING chunk's test round, and only while the structural arm is
   green; red there means dev changed the default-OFF render and re-capturing
   would bake the leak into the baseline. Era chain 1 `451c149ad…` (run-2 base)
   → era 2 `0aa2241c2c…` (C03), delta verified before re-capture: models gained
   exactly `qwen3.8-flash-next-heretic-q4` as an echo, `matrix.vars` gained
   exactly `fnher`, nothing else moved (double-capture diff clean, 6 kinds, zero
   "strata" strings).

New arms (additive):

* `test_c03_hf_pack_bytes_still_match_the_source_gate` (`RUN_HF_CHECK=1`) —
   answers the C03 friction that the source gate's byte evidence was recorded
   but not pinned. Anonymous tree reads only (no `Authorization` header on
   purpose: an ungated pack's evidence must stay re-checkable without a token):
   `Q4_K_M` trunk a complete 1..5 shard set at 10945472 / 682434912 /
   54400261312 / 47643214976 / 37673027808 (sum 140409884480 = the gate's
   130.8 GiB) and `mtp/mtp-…-Q8_0.gguf` at 4137429280. Re-upload or
   re-organization goes red instead of silently changing what the node pulls.
* `test_c02_orca_profile_serves_exactly_the_staged_paths` — the C02 review
   path-pairing deferral. Derives `dir`/`pack`/`stem`/`s1`/`s2` from the
   rendered `orca_pack` body and the tier from the rendered
   `STRATA_MODEL_ORCA`, then requires the arena's `--pack`, `--native`,
   `--ple-gguf` and `tokenizer` to be exactly those staged paths (this pack's
   PLE table rides in shard 1 per ORCA.md, so `--native == --ple-gguf == s1`),
   and that both shard halves are actually `orca_dl` destinations with a byte
   pin in `ORCA_SHARD_BYTES`. Derived on both sides, so a rename on one side
   goes red instead of a literal drifting with it.
* C04-era message class (deferred §9.6 item): the 5 bare-`KeyError` arms in
   `test_heretic_rungs_27b.py` (via a new `_model()` guard) and the 4 in
   `test_config_parity.py` (`test_cr5_display_presence`,
   `test_cr5_display_name_grammar` now assert absent ids "— awaiting CA2/CA3")
   fail with their designed message. A count-only residual map cannot tell a
   KeyError arm from suite breakage — the C02 round showed that costs a dev
   round to untangle.

Recorded, NOT asserted: the `-hf` loader hazard. `Q4_K_M/MTP/` holds only
shards 1+6-of-6 and spells them uppercase `-MTP-`, which defeats hf_check's
case-sensitive `-mtp-` skip and sorts ahead of the trunk, so llama.cpp's
`find_best_model` first-hit (case-insensitive `Q4_K_M[.-]`) would pick an
incomplete 2/6 set. It is a live-loader behavior question (MTP also needs
unmerged llama.cpp PR #27836), outside AC5's "resolves" wording — filed for
coord, asserted nowhere.

Posture (helm on PATH, gates off, C03 implementation UNCOMMITTED in the tree):
`python3 -m pytest charts/llama-swap/tests -q` → **38 failed, 304 passed,
5 skipped** (was 42/298/4; 344 → 347 collected = the two new always-on/gated
arms plus the orca pairing arm). Exactly the four routed arms moved red→green;
the counts differ from the coord's quoted 38/302/4 only by the added arms.
Fully green: `test_heretic_rungs_flashnext.py` 9+2sk (11 armed),
`test_flashnext_blast_radius.py` 5/5, `test_strata_off_parity.py` 3/3,
`test_strata_orca_rung.py` 16+1sk. Residual 38, all designed pendings, every
message read: C04 7 (`test_heretic_rungs_27b`), C04-era frozen-table growth 11
(`test_config_parity` 8, `test_new_roster` 2, `test_config_schema` 1), C05 13
(`test_catalog_contract`), C06 7 (`test_strata_q4_rung`). Armed pass
`RUN_HF_CHECK=1 pytest test_heretic_rungs_flashnext.py test_strata_orca_rung.py
test_hf_liveness.py` → 29 passed, 0 skipped. `npx --yes aislop@latest ci
--changes` clean.

### 9.9 C04 test round — source gate, loader-pick guard, C04-era matrix law (2026-10-30)

Run before C04 dev starts; covers STATE deferred[0] items (a)–(d). No existing
arm weakened.

**(a) C04 source gate re-verified live, no re-pin needed.** Anonymous recursive
tree read of `0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF`
(`gated: False`, 182 files): the ladder is FLAT and SINGLE-FILE, MTP embedded in
the file name — `RVN-Q4_K_M-mtp.gguf` **16,998,720,736 B** (exactly the number
recorded in `CF86_HF_REFS`' comment and RESEARCH [S22]), so the ref
`…:Q4_K_M-mtp` is correct and C04 needs no `draft:` sidecar and no split-family
exposure. Two neighbours are pinned alongside it because they are what makes the
suffix load-bearing: `RVN-Q4_K_M.gguf` = 16,547,399,968 B and
`Qwen3.8-27B-Heretic-Q4_K_M.gguf` = 16,547,400,032 B — a suffix-less ref does not
resolve to a slightly different build, it resolves to a *different file*. New
arm: `test_c04_hf_pack_bytes_still_match_the_source_gate` (`RUN_HF_CHECK=1`).

**(c) Loader-ordering churn guard, with the C03 finding as its provenance.**
`find_best_model`/`get_gguf_split_info`/`get_split_files` read from
`common/download.cpp@889edf43`: the sidecar filter is a **case-sensitive** name
test (`mmproj`, `imatrix`, `mtp-`, `eagle3-`, `dflash-`, `dspark-`), the QUANT
search is **case-insensitive over the full path** (a directory name can satisfy
it), only shard 1 of a split family is ever picked, and `get_split_files`
collects whatever shards exist **without checking the declared count**.
`llama_swap_testlib.hf_tree/hf_split_info/hf_is_model_file/hf_pick/hf_split_family`
mirror that faithfully; `test_c04_hf_pick_resolves_to_a_complete_file_set`
(`RUN_HF_CHECK=1`) runs the pick for every cf-86 ref:

* `qwen38-heretic` → `RVN-Q4_K_M-mtp.gguf`, single file, complete ✓ (this is the
  arm that, run against spiritfather at C03 authoring time, would have caught
  the hazard).
* `qwen3.8-flash-next-heretic-q4` → `Q4_K_M/MTP/…-MTP-00001-of-00006.gguf`,
  family = shards **1+6 of 6** — the C03 hazard, reproduced live and pinned as
  the known-broken shape (`C03_PACK_PICK`: exact pick path + exact family +
  declared count). Upstream fixing or re-shuffling that tree turns the arm red
  and re-pins through the test session, which is also the signal that coord can
  retire the C03 runbook note. The C03 file's hazard comment now points here
  instead of saying "needs verification".

Probes: helper faithfulness (split parsing, `mtp-` skip vs uppercase `-MTP-`
non-skip, shard-1-only pick), and the arm's non-vacuity — mutating the pinned
family, or pointing `qwen38-heretic`'s ref at the heretic-2 repo, both go red
with named messages.

**(b) `test_strata_off_parity` NameError repaired.** The §9.8 structural arm's
ConfigMap-metadata assertion referenced the deleted local `target`, so that
failure path raised `NameError` instead of the designed message. Now
`the {name} ConfigMap metadata diverged` (verified by mutating a copied fixture:
designed AssertionError). Suite-wide re-scan for the same class: symtable walk
over all 29 files flagging global lookups absent from the module namespace and
builtins → only `__file__`/`__conditional_annotations__` (runtime/compiler
dunders). Detector non-vacuity proven by re-injecting `{target}` into a scratch
copy: reported at the exact function and line.

**(d) C04-era matrix law corrected — the §9.8 version would have blocked C04.**
`cf86_matrix_growth_violations` forbade ALL combo change and asserted "only the
gpu-ai service overlay may put a letter into a set". False for C04: `q38her`
joins the **chart-level** `sets.main` (chunk task 3), which the gpu box and
every default-OFF render ride, so a sanctioned C04 render would have gone red
there and in `test_c03_ac3_gpu_render_preserved` — a false red costing a dev
round. Confined replacement, driven by `CF86_SET_ADDITIONS`
(`solo` ← fnher, `main` ← q38her):

* no baseline combo may disappear;
* a set may only gain letters its `CF86_SET_ADDITIONS` entry names;
* each gained combo must contain exactly one cf-86 id, and it must be one that
  this set is allowed to gain;
* the gained combo must be a baseline combo with exactly one member swapped for
  that id — the new rung takes an existing alternation slot and never opens a
  new co-residency class.

Probes (in-memory on the parsed OFF config): sanctioned C04 delta → clean;
`fnher` into chart main → named refusal; unpinned letter → refusal; pinned
letter with the wrong id → refusal; baseline combo dropped → refusal; `q38her`
gaining a `vl2bq4` partner → refusal.gpu-ai's own
`_cf86_matrix_violations` keeps its looser "new combo must pair a cf-86 rung"
rule: it guards the overlay's surface, it is green, and tightening it now is
churn, not a repair — the asymmetry is deliberate.

Cadence through C04 (for review): **no fixture re-capture before C04 lands** —
the structural arm is green today and must still be green immediately after the
C04 commit; the byte arm going red at that commit is expected and is the trigger
for the test-session re-capture, never for a dev edit. Expected C04-era delta of
the default-OFF render, and nothing else: `models` +`qwen38-heretic` as an
id-prefixed fail-fast echo (~17 lines), `matrix.vars` +`q38her: qwen38-heretic`
(1 line), `matrix.sets.main` expression +`| q38her` (same line, expansions gain
only `{qwen38-heretic, home-3b-v3}`-shaped pairs). The structural arm cannot be
exercised end-to-end before the chart edit exists (it renders the chart itself),
so the law was verified at helper level by simulation; the arm runs for real in
C04's round. Goldens: `tests/golden/{gpu,gpu-ai}.config.yaml` stay
byte-untouched — the approved-ID arms derive `golden-union − REMOVED_IDS +
CF86_NEW_IDS` (`test_config_parity::test_c02_1`) and the blast-radius arms allow
gained ids ⊆ `CF86_NEW_IDS`, so C04 requires no golden re-pin under this
lineage (chunk AC4's "goldens re-pinned" wording is flagged to coord).

Authorship-internal dedup (no assertion changed): the §9.8 C03 byte arm fetched
its own HF listing; it now calls `llama_swap_testlib.hf_tree`, so every cf-86
evidence arm reads the same listing the pick guard reasons about. Re-ran that arm
unarmed (skip), armed (pass) and negative (mutation still red).

Posture (helm on PATH, gates off, C04 not yet landed): `python3 -m pytest
charts/llama-swap/tests -q` → **38 failed, 304 passed, 7 skipped** — identical
failure set to §9.8 (C04 7 + frozen-table 11 + C05 13 + C06 7, every message
read), skips +2 = the two new `RUN_HF_CHECK` arms. Armed: `RUN_HF_CHECK=1
test_heretic_rungs_flashnext.py test_strata_orca_rung.py test_hf_liveness.py` →
29 passed; the two C04 evidence arms → 2 passed. `npx --yes aislop@latest ci
--changes` clean.

### 9.10 C04 test-repair round — census-key fault class + era-3 OFF re-capture (2026-10-30)

C04 dev round 1 cleared 17 reds (38/304/7 → 22/320/7, implementation complete
and uncommitted) and routed one validation fault back. Verified against the
landed render before editing; ruling MECHANICAL — the AC2 law and its intent are
unchanged, only the census discriminator was wrong.

**Fault 1 — `test_c04_never_two_dense_rungs_in_one_combo` census.** The arm
classed dense rungs by `-np 1`, which `${q36-common}` also injects, so
`qwen36-heretic`/`qwen36-huihui` (MoE: `-ngl 99` + `-ot "\.ffn_.*_exps\.=CPU"`)
joined the dense census and the law became unsatisfiable: 18 sanctioned
dense×q36 co-loads exist on the landed render (16 on HEAD, legal since
2026-10-18). Re-keyed on `-ngl 999`, the leg AC2 names: census = 12 ids, exactly
the `qwen38` dense family, `qwen38-heretic` included, MoE overlap empty, 0
clashes across all 165 combos. `NEW_ID ∈ dense_ids` and the ≤1-dense-per-combo
law are kept, and the arm now refuses to pass vacuously (census non-empty,
combos present, at least one combo actually containing a dense rung) — the
green side had never been exercised at authoring because the `NEW_ID` guard
aborted first.

**Fault class named, second instance.** *Domain-mismatched census* — instance 1
is §9.6's `arenas = set(INNER_MATRIX_VARS)` (matrix LETTERS collected where the
DNF parser yields model IDs: one arm vacuous, its twin unsatisfiable); instance
2 is this macro-shared flag. Its enabling class, the *early-abort guard that
masks the green side* (§9.8 FRICTION), recurs here too: an arm that stops at a
"chunk not landed" assert never runs the loop whose unsatisfiability would have
exposed the census fault while the file was still unwritten.

Discipline this implies, and the guard that now enforces it —
`test_c04_regime_censuses_are_mutually_exclusive`: a census key must (a) belong
to one regime family only — check the rendered `macros` map, where `-np 1` is in
BOTH `q36-common` and `q38-common` while `-ngl 999` is only in `q38-common`;
(b) be substring-safe against longer values (`-ngl 99` is a prefix of `-ngl 999`
and must never be a census key; `-ngl 999` is the longest `-ngl` value and also
catches the raw-cmd hatch `qwen38-rana`, which token-exact matching via
`cmd_flag_value` would miss); (c) be paired, in the same file, with a
mutual-exclusion assert over the two regimes so the misclassification goes red at
the census, not as an unsatisfiable law elsewhere; (d) sit in an arm that asserts
its own non-vacuity. Suite sweep for other censuses
(`grep 'in L.effective_cmd'` → 3 sites): the C03 file's `--fit off` census is
clean (that leg appears in no macro).

Probes: injecting a real `qwen38-heretic × qwen3.8-27b-q4` combo → named clash;
reverting the key to `-np 1` → the law goes red AND the new guard catches it
("the census keys are not regime-exclusive").

**Era-3 OFF re-capture (authorized by the §9.9 cadence).** Structural arm green
on the landed render (dev verified, re-verified here), so the byte fixture moved.
Delta verified before capture and again line-by-line at capture: models gained
exactly `qwen38-heretic` as an id-prefixed echo (15 lines), `matrix.vars` gained
exactly `q38her: qwen38-heretic`, `matrix.sets.main` gained exactly the `q38her`
alternative — one gained pair `{qwen38-heretic, home-3b-v3}`, a baseline pair
with one member swapped; every other object, entry and key byte-identical,
double-capture deterministic, 6 kinds, zero "strata" strings. Capture artifact
worth knowing when reading the diff: the `main` line shows 5 lines removed / 5
added because the inserted token moved helm's YAML fold — the expression string
differs only by `| q38her` (string-compare and expansion-compare both confirm).
Era chain: `451c149ad…` → `0aa2241c2…` → `dba1c075d2582b7512b073461d95c85b2d0f66ab0867d43a048f0037737e045f`.
C06 adds no llama.cpp catalog id, so era 3 should be this ticket's last
catalog-driven move.

Posture (helm on PATH, gates off, C04 implementation uncommitted in the tree):
`python3 -m pytest charts/llama-swap/tests -q` → **20 failed, 323 passed,
7 skipped**. The residual is exactly the two pending chunks — `test_catalog_contract`
13 (C05) + `test_strata_q4_rung` 7 (C06), every message read; parity 34/34,
roster 30/30, schema 22/22, blast-radius 5/5, off-parity 3/3, heretic-27B
10 passed + 2 gated skips. Armed: `RUN_HF_CHECK=1` across the four HF-bearing
files → 41 passed / 0 skipped; `RUN_FLAG_AUDIT=1 test_flashnext_regime.py` → 23
passed. Passed count is 323, not the projected 322, because of the one new guard
arm. `npx --yes aislop@latest ci --changes` clean (0 errors / 0 warnings); the
undefined-global symtable scan re-run over 29 files → dunder hits only.

### 9.11 Same round, second repair — C05 trio-scope (found by test-side sweep, not by dev)

While reading the C05 residual messages, the trio arm was found over-scoped at
authoring: `test_c05_trio_grep_three_surfaces` was parametrized over
`CF86_NEW_CATALOG_IDS` (5), but the plan Commands line and chunk C05 AC5 both
scope the trio grep to the NEW **Strata** ids (chart `strata.config.models` +
service `peers.strata.models` + catalog). The two llama.cpp family ids have no
service surface BY DESIGN — the gpu-ai overlay enables families, carrying matrix
letters (`q38her`) rather than ids; chunk C05 FORBIDS `services/**`, and C04's
own AC1 arm bans a models-layer entry for `qwen38-heretic` there. Left as
written, C05 dev would have been forced to violate C04 to go green — a third
instance of the unsatisfiable-law class (§9.6 letter-vs-ID census, §9.10
macro-shared census key; this one is scope, not membership, and it was latent:
the two params were red at the catalog assert, so the unsatisfiable service
assert had never been reached).

Repair: `CF86_TRIO_IDS` (3 Strata ids) drives the trio arm; registration for all
five ids stays AC1's job (`test_c05_new_ids_registered` already parametrizes the
full 5-id list, so no coverage is lost), and the family ids' live-serve side is
pinned by the C03/C04 gpu- render arms. New guard
`test_c05_trio_scope_is_strata_ids_only` pins the split — moving an id between
the lists now requires a law amendment. Probe: appending `qwen38-heretic` to the
trio list → guard red ("trio scope moved").

Posture after the repair: **18 failed, 324 passed, 7 skipped** — residual
exactly C05 11 (5 registration + hygiene + phantom + removed-return + 3 trio,
every message read; trio arms red at the catalog/chart assert = correct
pre-dev posture) + C06 7. Earlier §9.10 counts (20/323) include the 2 unsatisfiable
trio params and predate the +1 guard arm: 20−2=18, 323−2+1=324.

### 9.12 C06 test round — keys-vs-values (class instance 3), the per-arena pairing selector, and the scope-guard widening (2026-10-30)

C06 dev round 1 landed the implementation (4 files) and routed two reds as
validation faults. Both verified against the landed render before editing; both
MECHANICAL — the AC and its intent survive, only the validation expression was
wrong. Off-parity 3/3 green on the C06 render: no era-4 OFF re-capture is owed
(the q4 arena is a Strata inner arena; CR1.4/P5 echoes llama.cpp catalog ids
only, and the OFF byte arm proves the render did not move).

**Repair 1 — `test_c06_negative_pins_absent_from_the_q4_arm` (keys vs values).**
The arm asked `S.Q4_SLOT_SAVE_PATH in dict(S.arg_pairs(_profile()))`:
`arg_pairs` yields `(flag, value)` pairs, so the dict's KEYS are flags, and a
path value can never be a member — the arm was unsatisfiable for any correct
profile (`--slot-save-path /models/strata/sessions` renders exactly as pinned).
Repaired to assert the pair itself (`pairs.get("--slot-save-path") ==
Q4_SLOT_SAVE_PATH`) and added the self-non-vacuity assert the arm lacked
(`tokens` non-empty, else every negative pin in it passes on an empty profile).
Census-class instance 3: instance 1 §9.6 (matrix letters collected where the
parser yields model ids), instance 2 §9.10 (macro-shared flag as census key),
instance 3 this one (value tested for membership in a key set). All three are
the same underlying slip — a collection read at the wrong side of a pair — and
all three were invisible at authoring because an earlier guard aborted first.
Probes: session path removed from the profile → red naming the value; the old
keys-form re-tested on the landed render → still False.

**Repair 2 — `test_c01_memory_cgroup_and_engine_cap` (per-arena pairing).**
The pairing table read the engine cap from `PROFILE_PRIMARY_FILE`
unconditionally, so once the sanctioned cgroup pair moved to 100Gi it demanded
the IQ3_S arena grow to 95232 — contradicted by the per-pair law in
`test_c06_existing_profiles_stay_byte_unchanged_iq3_s_keeps_92160` and by the
byte-frozen pre-cf-86 capture of `strata-iq3_s.json`. Three arms, mutually
unsatisfiable under C06's five-arena shape. Repaired by keying the pair leg on
the cgroup: the profile that must equal the pair value is the arena the cgroup
was sized for (`PROFILE_Q4_FILE` under 100Gi, `PROFILE_PRIMARY_FILE` under
96Gi), and the law's real subject — containment — is now asserted directly for
every cap the render states (`cap <= cgroup MiB`).
Scope of the containment law matters: a universal "every profile must state a
cap" version of the intent would have been its own unsatisfiable arm — the
strix run shape states `--expert-cache`/`--resident-budget-gib` instead of
`--memory-limit-mib`, and its file is byte-frozen by the pre-cf-86 capture, so
adding a cap there is not this ticket's call. Probes: 96Gi + IQ3_S 92160 shape
still legal (selector covers both pair shapes); q4 cap forced to 92160 under
100Gi → "lockstep broken"; an IQ3_XXS cap of 103000 under 100Gi → containment
red; IQ3_S byte-pin vs the pre-cf-86 capture → green (92160 unmoved).

**Additive arms written this round (no AC changed).**
`test_c06_pack_profile_carries_no_ple_gguf_line` — setup.py@v0.2.7 emits
`--ple-gguf` only for ≤2-shard packs; the unsloth family has four shards, so a
hand-written sidecar would be wrong weights. Probe: injected sidecar → red.
`test_c06_q4_shard_family_is_the_four_shard_pack_it_stages_from`
(RUN_HF_CHECK) — no such arm existed: the q4 file had no live-HF coverage, so
the pack source was unpinned while the C03/C04 llama.cpp packs are pinned. It
reads the live HF tree with no credential (the anonymous listing IS the evidence
behind AC4's "no new secret material") and pins the four shard names+bytes, the
total, a complete 4-of-4 pick under the mirrored loader rule, and that the
profile's `--native` is that primary shard. Probes: shard 4 removed → red; one
shard's bytes shifted → red.

**Byte-total discrepancy (dev handoff vs live tree).** Dev's round-1 ledger
reports "Live tree: exactly 4 files, 111,334,256,784 B == setup pins
byte-identical". The live tree read here gives per-shard sizes
10,946,624 / 49,859,583,136 / 49,376,141,504 / 12,087,983,520 — all four match
the chart's pack comment — summing to **111,334,654,784**, i.e. 398,000 B above
the total the chart comment cites (values.yaml ~L2406). So the per-shard facts
hold and the cited SUM is a transcription slip (the 111.3 GB figure is setup's
rounded `download_gb`), not upstream churn. The suite pins the per-shard values
and the true total; the comment waits on the deferred docs round (README L41
96Gi + the host-prep note are stale for the Q4 pair too, and
`test_strata_runbook.py` pins that literal — docs and arm must move together).
Restating dev's own lesson: a baseline/live claim in a ledger carries the proof
triple (ref, tree state, verbatim numbers) or it is a citation, not a
measurement.

**Scope guards: c8 widened, and its twins were red too.** c8 admits no serving
surface at all, so any dirty chart/services tree reddened it mid-chunk, and a
range base (`CHUNK_BASE=merge-base`) reddened it on cf-86's own committed test
tree. Chosen design: **literal per-file admits** for exactly what cf-86's
chunks declare (`charts/llama-swap/values.yaml`,
`charts/llama-swap/templates/configmap-strata-profile.yaml`,
`services/gpu-ai/prod/values.yaml`, `charts/llama-swap/tests/*`) — no directory
admits — behind a `c8_admits()` function plus a **standing negative probe loop**
(`containers/strata/Dockerfile`,
`charts/llama-swap/templates/deployment.yaml`, `charts/home-assistant/values.yaml`,
`services/home/agents/prod/values.yaml`, `.github/workflows/ci.yaml` must stay
outside), so a widening cannot silently become a catch-all. **Manifest-driven
admits rejected**: the plan folder is itself admitted and rewritten mid-run, so
reading "Files in scope" would let the scoped party grow its own allow-list, and
agent-perms A9 window-greps literal admits inside the if-want block, which a
parsed loop cannot satisfy without re-pinning A9.
Same-class reds the routed item did not name, found by running the family:
`gate.sh` t14 and `agents-md.sh` c7 lack the same admits (dirty C06 tree: both
red on the cf-86 plan folder; `pipeline-gates/validation-fix.sh` t7 then fails
transitively because it runs agents-md.sh). Widened identically — plan folder +
the three serving files + the chart tests tree, literals only, gate.sh's "infra
dirs stay OUTSIDE the allow-set" sentence amended to name the exception. The
standing probe loop lives in c8 only (one copy of the machinery; t14/c7 keep
their own A9-windowed literals).
Probe evidence for all three: dirty C06 tree → rc 0 (rulesync-surface 19 ok,
gate 22 ok, agents-md 9 ok); dirty unadmitted `configmap-strata.yaml` → all
three rc 1; tampered c8 admit to `charts/**` → the probe loop itself fires
("a serving widening grew into a catch-all"); whole-ticket range
(`CHUNK_BASE=617e18488`) → all three rc 0; clean HEAD with the edited gate files
→ 19/22/9 ok and agent-perms 15 ok (A9 window-pins intact).
Environment note for anyone repeating the clean-HEAD comparison: a fresh
worktree cannot run the strata pytest suites — the `app-template` subchart
dependency is absent there and every render errors ("found in Chart.yaml, but
missing in charts/ directory"), so clean-HEAD pytest numbers are meaningless;
the gate suites do not render and do compare.

**Posture (helm on PATH; C06 implementation uncommitted in the tree).**
Per-file: q4_rung 11 passed + 1 gated skip, strata_render 25, blast-radius 5,
off-parity 3, catalog contract 18, orca 16+1, abliterated 14, heretic-27B
10+2, heretic-flashnext 9+2, config parity 34, new_roster 30, config_schema 22.
FULL plain: **343 passed, 8 skipped, 0 failed**. FULL armed
(`RUN_HF_CHECK=1 RUN_FLAG_AUDIT=1`): **351 passed, 0 failed, 0 skipped** — the
first fully-armed zero-red run of the ticket. The 2 above dev's projected 349
are the additive arms in this section, not a counting difference.

### 9.13 C06 docs round, test half — the shipped PAIRS doctrine pinned per doc (2026-10-30)

The docs (runbook note + parent README) are the only surface where the two-pair
doctrine exists: the render carries ONE cgroup (100Gi; 96Gi is the superseded-era
value), so render arms cannot see a doc that drops or un-pairs a leg. Seven arms
added to test_strata_runbook.py (file 11 → 18 tests), pinning the docs AS WRITTEN
— the note spells the conversation cache `32768 MiB x 16-slot`/`8192 MiB x 16`,
the README `32 GiB × 16 slots`/`8 GiB × 16`; house style, so token sets are
per-file and no doc was edited to unify them.

Pinned truths (per doc unless noted): both pairs as PAIRS (`96Gi` within a
bounded, period-free window of `92160`; `100Gi` of `95232`) in BOTH docs; the
per-rung/one-pod distinction (without it "two pairs" asserts two live cgroups,
which the render contradicts — the doctrine is pinned, not the wording); each
doc's cache spellings; `/models/strata/sessions` in both docs AND tied to
session files (path alone passes nothing); the 135–160 GB budget in both, and
in the note qualified by the Q4 shard total `111,334,654,784` beside it; the
`66560` figure carrying a supersession marker on its own line; and byte
arithmetic — the note's total and the chart-comment total must equal the
live-pinned `Q4_PACK_TOTAL` (imported from test_strata_q4_rung, which reads the
HF tree), all four shard byte counts stay in the chart comment, and the
superseded slip `111,334,256,784` must not return (it already fired once on the
pre-round values.yaml — the real-world proof the arm matters).

Honest absences (reported, not manufactured): the README does not state the
111,334,654,784 total — the note and the chart comment carry it, so the
budget-qualification assert is note-scoped. `_flat` joins hard-wrapped lines but
keeps blank-line paragraph breaks, and pair windows exclude `.` — a match cannot
bridge sentences; patterns use `\s+` wherever a doc may have wrapped.

Non-vacuity: 24 mutation probes via monkeypatched S.read (docs never touched on
disk) — drop either cap, either cache spelling, the sessions path or its
session-files link, the 111 GB total, the 135–160 budget, unlabel 66560, or
re-introduce the byte slip in values.yaml → the owning arm goes RED naming the
cause; substituted HEAD text turns all seven arms RED. One probe initially
self-missed (double-escaped `\\s` in the probe regex, not the arm) — corrected
and re-proved.

Render unmoved: `helm template gpu-ai-llama-swap` (7-flag set) byte-identical
HEAD vs dirty tree (sha 37692703… on both), values.yaml delta verified
comments-only; goldens/off-parity untouched (3/3 green).

Scope-guard widening follow-on (same class as §9.12, same KEEP pattern): the
docs round dirtied two never-admitted files — the runbook note and the parent
README — reddening c8/t14/c7 on the docs round's own tree. Widened with exact
file literals (never a directory) in all three, and the c8 standing probe loop
gained `.agents/notes/strata-remediation-plan.md` to prove the notes admit
cannot silently grow to `.agents/notes/*`. Probes: dirty tree 19/22/9 ok;
unadmitted configmap-strata.yaml and the sibling note both still rc 1 in all
three; whole-ticket range rc 0; agent-perms 15 ok (A9 window-pins intact).

Posture (helm on PATH): per-file runbook 18, q4_rung 11+1, render 25,
off-parity 3, blast-radius 5, catalog 18. FULL plain **350 passed, 8 skipped,
0 failed**; FULL armed **358 passed, 0 failed, 0 skipped** — exactly the §9.12
counts +7 arms, render byte-unchanged underneath. aislop ci --changes: score
100, 0 errors, 0 warnings.

### 9.14 Revision round 2 — C07 test half: the staging laws RE-HOMED from the render to the image (2026-10-31)

One authored pass covered both appended chunks (§9.15 is the C08 half). C07 is a
pure lift-and-shift: the ~330-line values.yaml init body becomes three baked
files (`containers/strata/files/{fetch_models.sh,hf_fetch.py,byte_pins.env}` →
`/opt/strata/bin/`), so every law the suite ran over the RENDERED script body
lost its subject and had to move with the code — a suite that kept grepping the
render would go falsely red at C07 landing, which is the failure mode the launch
called the crux of the re-anchor.

Law homes after the move: driver-body laws (no shell HTTP client, guard-before-
bytes ORDER per pack, marker skip-guards, the orca touch-after-pack ordering,
sessions mkdir exactly once, checkout/claim guards, `--backend hip`) →
`test_strata_image_fetch.py` reading `S.FETCH_SH`; downloader-mechanism laws
(stdlib urllib, two modes, `.part` wedge/resume/rename, the redirect-trust law
— no-follow handler WIRED into `build_opener`, `redirect_request` returning None
in its own body, Bearer gated to the token host, 4-hop cap, refusal message) →
the same file reading `S.HF_FETCH_PY`; byte-literal laws → `S.BYTE_PINS_ENV`
(name-shaped assignment + exact literal SET, so a 5th byte literal needs a plan);
the pairing/env-contract/render laws (exec-form command, empty args, the chart-
side script body + mkdir gone, mounts/resources/image/securityContext byte-
unchanged, the re-pinned strix exe) → `test_strata_thin_init.py` (11 arms); the
image-build laws (COPY into `/opt/strata/bin` + exec bit, verify extension
`sh -n` + `py_compile` + `test -x/-f` trio + the surviving `test -f setup.sh`,
**the build never executes the driver** — no fetch URL in a RUN, no download at
build time) and the v0.2.8/0.1.54 re-pin (tags, README ledger rows, clone tag =
flavor tag, one engine-label fact across Dockerfile/README/values.yaml, stale
`0.2.x`/`0.1.52` absence over executable lines only) → `containers/strata/tests/
test_dockerfile.py` (+6 arms).

Library moves: `strata_testlib` gains `FETCH_SH`/`HF_FETCH_PY`/`BYTE_PINS_ENV`/
`BIN`, `body_lines()` (non-comment lines — comments NAME curl to forbid it) and
a generalized `staged_paths(script, fn, tier)` shared by the render-era pairing
arms and the image-era arms (s2/s3 optional, so the C08 2→3 shard drift cannot
silently vacate the layout law). `live_code_grep` now skips `.pytest_cache` —
its docstring already claimed caches were excluded; the first sweep-grade
absence arm (`strata-abliterated`, a live id today) exposed the gap by matching
pytest's own nodeid cache.

Existing arms re-sourced, not weakened: 7 script-text arms in
`test_strata_orca_rung.py` (their `_init_script()` now reads the driver; the
urllib fact moved to `hf_fetch.py`; the byte-pin arms read driver+`byte_pins.env`
as ONE program with `_unpinned_legs()` accepting a literal OR a pins-assigned
var; `_orca_download_legs()` resolves pins vars so the profile↔leg pairing law
survives the literals leaving the leg lines; the marker arm orders against the
`orca_dl` legs instead of byte literals), and 1 in `test_strata_q4_rung.py` (the
sessions mkdir). Two wave-neutral facts stay render-side where they belong: the
env contract (scalars + the one `hf-token` secretKeyRef) and the pod shape.

Wave law inside the file set: C07 lands BEFORE C08, so the image arms pin
C07-ERA content — BOTH packs staged, four byte literals, the `abl` pseudo-family
routing present — and every C08 delta (SC117 absence, IQ4_XS trio) lives only in
the §9.15 file; two guard classes keep the halves from moving early: wave guards
(green now, red if a table or the profile-file constant flips before its dev)
and C08-era flip targets (red now).

Deviation / open question for coord: the launch asked the build-verify arms to
cover "a --help/dry-run of the entrypoint". A verbatim port of the init body has
no argument parsing, and the chunk pins the verify shape explicitly (`sh -n`,
`py_compile`, `test -x`/`test -f`), so the arms follow the CHUNK; the launch's
intent is pinned as the opposite hazard instead — the build must NOT run the
driver (an executed fetch would attempt ~183 GB inside CI, the storage physics
DECISIONS already ruled out for pre-baked packs).

Non-vacuity — the port-preview probe (test-session scratch, not committed): the
CURRENT render body was split mechanically (heredocs → `hf_fetch.py` with mode
dispatch, byte literals → `byte_pins.env` vars, legs pass vars) and fed to the
arms through `S.read`. Result: **all 14 image arms PASS a faithful verbatim
port**, and with the same bodies installed the whole orca/q4/abliterated trio
runs **0 red at the C07 landing posture** — the lift is law-preserving, and the
33 designed-red arms below are red for file absence, not for over-specification.
Ten negative mutations each turned the OWNING arm red (curl replaces the
downloader; handler defined but not wired into `build_opener`;
`redirect_request` defers to `super()`; Authorization on every hop; marker
touched before the pack; a byte literal drifting by 896 B; the token spelled
into argv; the sessions mkdir dropped; both pack guards moved below the legs;
`hf_fetch.py` invoked as a relative path / pins never sourced). Two probes
initially did NOT bite and exposed arm bugs, both fixed before handback: the
guard arm counted the download invocation itself as a guard (the invocation
names the venv interpreter too), so it now matches the `[ -x …/.venv/bin/python ]`
/ `[ -d "$ggufpy" ]` idioms per pack and requires BOTH above the first leg; the
trust-law arm accepted any `return None` anywhere, so the handler is now pinned
by class + `build_opener(<Class>())` wiring + a body-scoped `return None` with
no `super()`.

Scope-guard widening (same class as §9.12/§9.13): C07 makes `containers/strata/`
a declared serving surface of this ticket, so c8/t14/c7 gained the exact paths
`chunks/C07.md` names — Dockerfile, README.md, the three `files/` entries one by
one, and `containers/strata/tests/test_dockerfile.py`. No directory admit. The
c8 probe loop lost its `containers/strata/Dockerfile` entry (its stated premise,
"cf-86 builds no image", is superseded by U9.4) and gained two replacements:
`containers/strata/.dockerignore` and `containers/music-assistant/Dockerfile`.
Re-proved after the edit: three gates PASS on the dirty tree (19/22/9 ok), an
unadmitted sibling under `containers/` (fabricated probe file) reddens all three
by name, and agent-perms stays 15 ok (A9 window-pins intact).

Posture (helm on PATH, per-file discipline — never count-only). New-file reds:
image_fetch 14/14 red naming the missing files; thin_init 5 red (exec form,
boot-guard interface freeze, script body, chart-side mkdir, strix 0.1.54) /
6 green byte-unchanged posture; container test_dockerfile 9 failed / 15 passed
(6 new arms red + 3 pre-existing pin arms now red on the re-pin — tag pair,
literal-tag tripwire, README pairing — every message naming 0.2.7-vs-0.2.8);
re-anchored arms 7 red in orca + 1 in q4. FULL plain **351 passed, 9 skipped,
41 failed**; FULL armed (`RUN_HF_CHECK=1 RUN_FLAG_AUDIT=1`) **360 passed,
41 failed, 0 skipped**. The 41 = 14 + 5 + 14 (new-file designed reds, §9.15's
14 included) + 7 + 1 (re-anchored); no previously-green law weakened, and the
armed run turns the new C08 live tree arm green. aislop ci --changes: score
100, 0 errors, 0 warnings.

### 9.15 Revision round 2 — C08 test half: the rung-shift arms and the live-pinned IQ4_XS table (2026-10-31)

`test_strata_c08_rung_shifts.py` (18 arms) asserts the C08 POST-state; it is red
by design until C08 lands (3 wave guards green now, 1 live arm gated on
`RUN_HF_CHECK=1`).

Live byte table (anonymous HF tree API, 2026-10-31, flat repo root — the read
answers the chunk's open flat-vs-per-quant-dir question instead of leaving dev
to guess): `orcarouter/Qwen3.8-Flash-Next-Uncensored-GGUF` →
`Qwen3.8-Flash-Next-Uncensored-IQ4_XS-00001-of-00003.gguf` = **44,766,155,936**,
`…-00002-of-00003.gguf` = **44,735,995,008**, `…-00003-of-00003.gguf` =
**7,971,004,256**, Σ = **97,473,155,200** — identical to the chunk/RESEARCH R4
[B7] figure, so no render-truth delta to flag. The `-IQ4_XS-MTP-…` sibling
family (46.66/46.60/6.98 GB) exists in the same tree and is deliberately NOT
staged, matching C02's experts-only posture. The live arm re-pins the table AND
re-proves the gating premise the token rests on (resolve/main without a
credential → 401/403, metadata public, bytes not).

Arms: SC117 absence sweep (arena gone from the inner config, `matrix.vars.c`
gone, `sets.main` literal `(p | s | o | q)`, the profile file gone from the
ConfigMap and the template, service env `q3,orca,q4` + `STRATA_MODEL_ORCA=
orca/IQ4_XS`, peers == the four-id wave, zero `strata-abliterated`/`abliterated-
iq3_xxs` hits over live surfaces, catalog entry deleted with the orca NAME
flipped while its frozen id and `modelID` stay, image files lose every
`abliterated|SC117|abl_pack|abl_dl` leg while orca routing SURVIVES); orca
IQ4_XS render post-state (profile file key `strata-orca-iq4_xs.json`,
`model_name`, pack/native/ple-gguf/tokenizer paths with PLE still carried in
shard 1, conv-cache 8192-only with the 32768-negative and the 92160-cap/cgroup-
unchanged math, and the other three profiles — q4's FINAL pins especially —
byte-unchanged); image-side post-state (three IQ4 literals in `byte_pins.env`
with the Σ comment and an exact-set guard, old pairs gone, three-shard staging
with exactly three `_dl` legs writing `$s1/$s2/$s3`); and the C01 file's
retirement receipt. Existence gates precede the C08 image arms so they are
never vacuously green — they name C07 as the prerequisite (R4's ordering law).

Measured correction to the chunk text (render truth over prose): C08.md's
frozen-table line ("CATALOG/GPU_ECHO/GPUAI_LOCAL −1; test_config_parity
34→33/26→25") recomputes to ZERO movement — measured live, no Strata inner id
appears in `CATALOG_IDS` (60), `GPUAI_LOCAL_IDS` (15), `GPU_ECHO_IDS` (26) or
`GPUAI_LOCAL_CATALOG_IDS` (22): inner arenas never join the outer matrix, which
is itself a pinned law in the abliterated suite. The real deltas are all in this
suite's own tables: `CF86_NEW_CATALOG_IDS` 5→4, `CF86_TRIO_IDS` 3→2,
`INNER_MATRIX_VARS`/`INNER_PROFILE_FILES` drop `c`, `INNER_IDS` 5→4, and
`PROFILE_ORCA_FILE` renames to `strata-orca-iq4_xs.json`. The four outer lengths
are pinned exactly by a wave guard so a mis-motivated "−1" edit reddens instead
of quietly shrinking a table.

C08-landing flip list (the test session's own mechanical commit, never dev's):
retire `test_strata_abliterated_rung.py`; the table flips above; append the
four-id state to `evidence/strata-peers-expected.yaml` `models_states` AND amend
the monotone-non-decreasing law in `strata_peers_evidence()` in the same edit (a
shrinking wave violates it as written — the amendment is the recorded shape,
not a workaround); retire the C07-era-only arms that the C08-era preview proved
go red at the C08 posture — 4 in `test_strata_orca_rung.py`
(`…abliterated_stage_keeps_the_byte_pins…`, `…orca_stage_pins_the_orcarouter_byte_sizes`,
`…orca_profile_serves_exactly_the_staged_paths` (tier+pack literals),
`…reuse_source_marks_the_pack_only_after_it_builds` (abl_pack ordering)) plus
three content deltas in `test_strata_image_fetch.py` (the four-literal set → the
IQ4 trio, the C07-era pack paths/repos arm, the per-pack guard loop dropping
`abl_pack`). The §9.15 file already carries the replacements, so no law is
dropped, only re-pinned.

C01 law-retirement ledger (what the deleted file's 15 arms leave behind): the
arena-side laws (served entry, serve flag surface, third matrix alternative,
roster/profile agreement, profile validity, IQ3_S-pair envelope, distinct paths,
frozen inner alias, node-bleed flags on THAT profile, keyless-before-orca) die
with the arena; the general laws they carried have existing homes — keyless serve
path (`test_strata_orca_rung.py`, `test_strata_q4_rung.py`,
`test_strata_thin_init.py`), pre-cf-86 profile preservation against the captured
fixtures (orca + q4), no `engineProfile*` keys in the inner config
(`test_strata_config_schema.py`), peers==served-wave (wiring + orca + the lib
wave table), and per-arena bleed-flag absence (each remaining rung file pins its
own banned set; the lib carries the shared token lists).

Posture: 14 designed-red (sweep + post-state arms), 3 green wave guards (the
five-id catalog/peers/inner tables, the four sweep-invariant outer tables), 1
live arm green armed, and the C08-era image arms green against the synthetic C08
file edit in the port-preview (with two incomplete-edit mutations reddening
them — SC117 legs left in, one IQ4 literal missing).

### 9.16 C07-fixture-repair round — the re-pin-arms-vs-frozen-fixtures class, strix era chain (2026-10-31)

Routed by validation_at_fault: five arms mutually unsatisfiable by dev — the
three preservation arms (abliterated C01, orca C02, q4 C06) deep-compared the
strix profile against the era-1 fixture pinning
`/opt/strata/components/engine/0.1.52-linux-x86_64-hip-halo`, while C07 AC3/U9.4
plus the re-pin arms (image-fetch, container three-surface arm) DEMAND 0.1.54 —
the 0.1.52 dir is absent from the 0.2.8 image, so the fixture was an ACTIVE
false pin (a profile exe pointing at a nonexistent path is a runtime strata
error, by the three-surface arm's own doctrine). PROVENANCE routes a needed
re-pin coord -> test session.

Adjudication — ERA CHAIN, not scoped arms. The scoped-arm alternative (exempt
`{exe, lib_dirs}` from the three deep-equals and pin that pair separately) was
rejected: it cuts an exempt-key hole into three law arms that a later round can
widen, and it strands era-1's full picture as narrative only. Chosen shape:
era-1 stays byte-frozen on disk; an era-2 capture is APPENDED in
`evidence/strata-profiles-c07-repin/` (strix only); the preservation arms read
the era map `PROFILE_FIXTURE_ERA`/`profile_fixture()` in strata_testlib and stay
whole-file deep-equals. The law holds transitively: render==era-2 (three arms)
AND era-2==era-1 modulo the sanctioned pair (new delta arm) => every key except
that pair stays byte-frozen vs pre-cf-86 — and the chain is machine-re-verifiable
forever because era-1 is still on disk.

Capture facts (verified programmatically BEFORE re-capture): primary
`strata-iq3_s.json` 0/15 keys moved — its exe/lib_dirs ride the version-free
claim-compiled pack root, an engine re-pin cannot touch it, and the delta arm
asserts no era-2 primary file exists (a false pin otherwise). Strix 2/13 keys
moved: exactly `exe` + `lib_dirs`, version segment only (0.1.52 -> 0.1.54
halo). Double-capture clean. shas + era chain in the new dir's PROVENANCE.md
(era1 `28d0ed389d…`, era2 `547ba10d8e…`), cross-pointer added to era-1's.

New arms (test_strata_strix.py, file-only):
`test_c07_strix_fixture_era_delta_is_only_the_engine_root_pair` — era-1 pins the
0.1.52 literals (era files are append-only history), moved set == {exe, lib_dirs},
era-2 pins the 0.1.54 literals exactly.
`test_c07_strix_fixture_ties_to_the_built_halo_root` — fixture exe/lib_dirs ==
THE halo root the containers/strata Dockerfile itself COPYs and test -x-es:
the fixture cannot silently drift back, and a future image re-pin reddens this
arm (plus the container three-surface arm) BEFORE any render arm can go stale —
the era chain then re-runs through the test session.

Mutation probes (restore by file copy, never `git checkout --`): era-2 label
drift -> both red; silent drift-back to 0.1.52 -> both red (the launcher's
anti-drift requirement, proved); era-1 edited -> delta arm red, ties arm green
(correct scoping); Dockerfile re-pinned to 0.1.55 without a fixture move ->
ties red, delta green (the pending-era-move shape); Dockerfile naming TWO halo
roots -> ties red. Restored tree diffs clean vs backups.

Probe-gap class (dev's side-note, folded in): the §9.14 port-preview 41-count
did not anticipate this red. The class is the re-pin-arms-vs-byte-frozen-fixture
interplay: a chunk that re-pins a rendered path literal ALSO reddens every
fixture-era capture covering that surface; the preview could see the red, but
the arithmetic classified the surface as surviving rather than as a routed
fixture round. No further exposure is expected on this ticket: §9.15's flip
list already pins the byte_pins content era for C08.

Posture (recomputed — the launch projections 378P/390P predated the +2 new
arms and the 390 was one off): FULL plain 14F/380P/9S, armed 14F/389P/0S, the
14 = C08-era arms only, every message read. Per-file: strix 14P, abliterated
14P, orca 16P+1S, q4 11P+1S; containers suite 24P; gates 19/22/9/15 rc 0;
aislop ci --changes 0 errors / 0 warnings.

Deferred to the C08/docs round (dev's other side-notes, not test surfaces):
stale `services/gpu-ai` comment wording; the host-prep note's home.

### 9.17 C08 landing flip round — the by-name ledger (the undercount-class fix) (2026-10-31)

The zero-red moment of the revision: after this flip commit the whole suite
carries NO designed-reds (plain 0F/375P/8S, armed 0F/383P/0S — 8S not 9S
because one hf_live-gated arm retired, see ledger).

Friction class recorded first: **flip-list undercount**. §9.15's mechanical
flip list named ~10 surfaces; dev's C08 r1 landing produced 34 flip-dependent
reds. The contract that closed the gap was dev's FLIP ATTRIBUTION — every red
by NAME with its message — and the convention going forward is exactly that:
enumerate flips by arm name, never by count ("~N" is how a list goes stale the
wave it describes lands). The old 10-name list was used only as a cross-check;
the attribution was worked message-by-message.

Also on the bus: STATE.json arrived broken from the coord edit (handoffs array
missing its `]`, dangling comma, chunks-object closer eaten — 3 byte-level
repairs, content untouched, verified with json.load before anything else ran).

Flip ledger (by file):

- `test_strata_abliterated_rung.py` — RETIRED wholesale (14 arms). Law homes
  were pre-declared in the §9.15 retirement ledger and verified by the
  retirement receipt arm; the §9.16-era preservation trio had already moved
  its surviving law into orca + q4.
- `test_strata_c08_rung_shifts.py` — `test_wave_c07_era_tables_still_carry_
  the_five_id_state` retired (pre-state guard; its job ended when the tables
  moved atomically; `test_c08_catalog_wave_tables_shrink_with_the_sweep` is
  its post-state successor, the outer-tables guard stays).
- Tables (strata_testlib): `INNER_MATRIX_VARS` drops `c`; `INNER_PROFILE_FILES`
  drops the abliterated row; `INNER_IDS` 5→4; `PROFILE_ORCA_FILE` →
  `strata-orca-iq4_xs.json`. `ABL_ID`/`PROFILE_ABL_FILE` constants KEEP —
  the C08 absence arms pin the swept id/file by name (absence needs the name).
  Trio truth correction: the launcher's "(strix,q4)" trio text was garbled —
  render truth (`CF86_TRIO_IDS`, trio-grep law) says `[ORCA, Q4]`; strix
  predates cf-86 and was never in the trio table.
- `evidence/strata-peers-expected.yaml` — four-id post-sweep state APPENDED to
  models_states (history kept verbatim) and models_allowed TRIMMED to four.
  The trim is not optional: the loader's own law (`last models_states ==
  models_allowed`) forces it.
- `strata_testlib.py` wave law amended (the §9.15-declared amendment, the
  recorded shape): additions remain the rule; the ONLY sanctioned shrink is a
  removal-only transition dropping exactly {ABL_ID}; history states may name
  ABL even though it left the final allowed set, every other outside-id is a
  phantom.
- `test_strata_thin_init.py` — exe-tuple loop drops the retired abl profile
  file; scalar law flips to `q3,orca,q4`, `STRATA_MODEL_ORCA` scalar
  `orca/IQ4_XS`, and a NEW absence arm: `STRATA_MODEL_ABL` must not come back.
- `test_strata_orca_rung.py` — flipped: frozen-name helper auto-clears 4 arms
  on the table flip (residency-cmd, pack-paths distinctness, four-profiles);
  matrix-extend set drops ABL; model_name literal → `…-orca-iq4_xs` (dev
  moved it with the quant — the frozen-ID law covers the llama-swap arena id,
  not the profile-internal model_name); envelope-identity law AMENDED for
  exactly one flag (conv-cache 8192 — the U9.2 arithmetic, c08 file carries
  the fit proof); staged-paths pairing tier → IQ4_XS with legs s1..s3;
  byte-sizes arm → live-pinned IQ4 trio (Σ 97,473,155,200).
  Retired: `abliterated_stage_keeps_the_byte_pins…` and `reuse_source_marks_
  the_pack_only_after_it_builds` (C01-path content arms, successors in
  image_fetch pin-set + c08 marker law), and `pack_pins_still_match_the_live_
  hf_trees` (judgment call: its subject artifacts — SC117 + IQ3_XXS pair —
  no longer ship; the live law survives in the C08-era live arm, which re-
  reads the orcarouter IQ4_XS tree AND its 401 gate). Orphans swept with them:
  `HF_REPO_ABL`, `ABL_SHARD_BYTES`, `_tree`, `hf_live`, urllib/json/os imports.
- `test_strata_q4_rung.py` — alternation arm renamed five→four arenas (law
  unchanged); peers arm pins the C08-final four-id card order.
- `test_catalog_contract.py` — CF86_NEW_CATALOG_IDS 5→4, CF86_TRIO_IDS 3→2,
  trio-scope guard re-pinned to the new trio (the "law amendment, not a test
  edit" clause in that guard is what authorizes this flip line).
- `test_strata_image_fetch.py` — byte-pins arm becomes the exact-era-set law
  (trio assignments + Σ-comment rides + no extra literal); pack-functions arm
  flips to the IQ4 3-shard flat-root paths + a POSITIVE absence arm for
  abl_pack/SC117; guard-ordering loop drops the retired abl_pack; env_contract
  arm flips the pseudo-family law to orca-ONLY with the abl case-arm absence
  assert.
- Auto-cleared by the evidence fix, no arm edits: wiring 2, config_parity
  [gpu-ai], blast_radius ac2, orca peers-once.

Mutation probes (file copies, restored, tree diff clean): unauthorized wave
shrink (drop strix) -> amended law raises; final-state != allowed-set ->
loader law fires; SHARD3 pin deleted -> all three byte-pin families red
(image_fetch exact-set, orca byte-sizes, c08 trio); synthetic `FAM = abl`
revival in the driver -> env_contract absence arm red (the c08 image-files
absence arm pins abliterated-plumbing STRINGS and correctly stays green —
env_contract is the FAM-routing law carrier).

Carried to the docs/review round (NOT test surfaces): dev's DEVIATION —
charts/README.md post-sweep false pins (the IQ3_XXS-in-envelope sentence, the
96Gi×32Gi rows) — and the host-prep note's SC117/96Gi wording (cf-77 route).

### 9.18 Docs round, law half — the runbook note's orca-quant block pinned (2026-10-31)

Tree: dev's docs round dirty (host-prep note §3.3/§3.4/§4 post-C08 rewrite,
hf_fetch.py header wording, fetch_models.sh git mode 100755 staged) + this
law half. Runbook suite 18→19 arms.

Law additions:
- `DOC_TOKENS["runbook note"]` +2 windowed tokens — the trio Σ
  `97,473,155,200 B` and the pack path `packs/orca-iq4_xs` (ride the existing
  token arm; all pre-existing windows kept byte-identical).
- New arm `test_c08_note_arithmetic_and_cleanup_trio_agree_with_the_pinned_
  ship` (the 19th): the note's orca block must SUM to the live-pinned trio —
  Σ imported from `test_strata_c08_rung_shifts.IQ4_PACK_TOTAL` (with the
  pin-sum guard mirrored from the q4 totals arm) and all three per-shard
  comma-groups cited, so the cited total stays hand-re-derivable — plus the
  cleanup trio law (`rm -f /models/strata/.pack-orca` named, marker-line-FIRST
  window, `tier-INDEPENDENT` WHY, `.setup-ABL` spelled as the driver writes
  it) and strix's honest no-cap shape (prose + table cell).
- Law-design note: table-cell windows bound on PIPES, not periods — the first
  draft's period-bounded window died on the dot inside `…strix-iq3_s.json`
  and reddened the law, not the doc. Fixed the law; the note was never touched.

Record truth — dev's two corrections of coord-draft errors, now law-pinned:
- **strix-no-cap**: the caps table's strix cap cell is `none declared` and the
  prose names the bound as the `--expert-cache 24576`/`--resident-budget-gib
  55` hypothesis pair + the pod cgroup — #1601's pairing covers THREE rungs,
  not four. A falsified cap cell (the coord draft said four) reddens the arm.
- **marker-path**: the cleanup trio names `/models/strata/.setup-ABL` — the
  driver's own `MARK="/models/strata/.setup-$TOK"` shape — not the coord
  draft's invented path. Probe D3 (.setup-ABLITERATED revival) reddens it.

No new law needed for fetch_models.sh git mode: the image's exec bit comes
from the Dockerfile's own `chmod 0755 /opt/strata/bin/fetch_models.sh`
(build-side law, containers suite); the git mode 100755 is repo hygiene,
consistent with intent, and nothing test-side should depend on git bits.
The earlier-deferred "stale services/gpu-ai comment wording" item is CLOSED —
the C08 impl sweep took that surface with it (zero strata-flavoured abl/
IQ3_XXS/96Gi wording left; the c08 absence arm pins the surfaces by grep).

Probes (file copies, restored, note diff-clean): D1 Σ last-digit drift ->
token arm + arithmetic arm both red; D2 pack-path drift -> token arm red;
D3 falsified `.setup-ABL` line -> arithmetic arm red; D4 strix cap cell ->
92160 -> arithmetic arm red. (First probe round's sed/argv anchors were
mis-specified — nothing mutated, caught by the helper's own assert, re-run
clean; §9.16 file-copy discipline held.)

Posture: per-file runbook 19P/0F; FULL plain 0F/376P/8S, armed 0F/384P/0S
(+1 arm exactly vs §9.17 posture); containers 24P; gates 19/22/9/15 rc 0 on
the dirty tree; aislop ci --changes 100, 0/0/0. STATE.json untouched this
round. No commits.

### 9.19 C09 test round (pre-C09-dev) — ornith carry + arena, the by-name flip ledger (2026-10-31)

Wave 9 kickoff (U11: owner proceeds C09). This round authors EVERY designed-red
C09 arm before dev touches anything, applies the §9.17 by-name flip list, extends
the gate admits (pre-authorized admit-lag class, third occurrence), and probes
non-vacuity. Baseline entering the round: 0F/376P/8S plain, 0F/384P/0S armed,
containers 24P, gates 19/22/9/15.

New files (the C09 pair):
- **test_strata_c09_ornith_carry.py** — image/driver side, 17 arms + 1 live arm:
  patch 2-hunk shape law (hunk COUNT is law — a third hunk = re-research per the
  chunk Notes), per-hunk content (kNativeHBytes 1024→2048 removal+addition;
  X(12) into STRATA_D_FMTS), >=2 comment lines citing #3574 + the drop trigger,
  build COPY + git apply before the .git rm, verify layer (`git apply --check
  --reverse` + both grep assertions — the ONLY pre-merge proof since CI never
  compiles HIP), README [C2] digest pair + 0.1.55 exe rows; the claim-checkout
  migration laws (marker-keyed + content-compared + carry-N re-arming, cp -a
  source-only sync list, rsync ban (baked-tool law), build-hip wipe before
  recompile, guard<sync<recompile<marker ordering = loud-fail law, and the
  whole-script data-state negative: bare `rm -rf "$SRC"` + any rm touching
  Strata-data/packs/.venv/strata-*.json/.dl-/.pack-/.setup-/.done/engine/ are
  offenders); the GGUF-direct orn legs (three anon hf_fetch calls with the
  verbatim repo paths, DECISIONS citation in the orn arm, .dl-ornith skip-guard
  before / write after the complete set, NO pack and NO HF_TOKEN in the window,
  original repo names under Strata-data); byte_pins three literals + the Σ==sum
  anti-slip law; and the live arm (RUN_HF_CHECK=1): tree paths+sizes == the
  constants, ranged resolve of shard 2 answers 206 with GGUF magic and NO Bearer
  challenge — the ungated premise proven live 2026-10-31 (gated=false), the
  mirror-image of orca's gated-trio law.
- **test_strata_c09_ornith_arena.py** — chart side, 11 helm arms: residency
  contract (ttl/unloadTimeout/checkEndpoint equality, ulimit-wrapped cmd
  byte-mirroring the primary except the profile file, keyless api_key), env arms
  (ALLOWED_HOSTS + STRATA_DENSE_MMQ=1 per #3926 — chunk-declared, absence is
  drift), alias anti-split parameterized (chunk freezes the ARENA id, not the
  alias), matrix letter **n** with the QUOTING law (see law fixes), five-arena
  alternation + explicit ornith×q4 never-co-load (the two biggest pinned arenas),
  q36 closed-world ⊆ Q36_SURFACE + REQUIRED {--native,--max-context 262144,--mtp
  2} (PARAMETERIZED per the chunk dev-round gate: dev's setup.py@v0.2.9 +
  engine.hpp read is the authority; legitimate generated additions re-pin
  through the test session, never a silent dev edit), flash-next-only flag-class
  negatives (--conversation-cache*/--slot-save-path/--memory-limit-mib cannot
  parse on the q36 surface), --native original-names/Strata-data/no-pack,
  model_name honesty (names ornith, never borrows flash-next, admits the q4
  class), claim-compiled-engine exe law (packaged halo roots are UNPATCHED —
  the gfx120x-only caveat made executable), configmap +strata-ornith-q4.json.

Flip ledger BY NAME (the §9.17 discipline):
- strata_testlib.py: +ORNITH_ID/PROFILE_ORNITH_FILE/CHECKOUT_MARKER/
  ORNITH_DL_MARKER/HF_REPO_ORNITH/ORNITH_SHARD_PATHS/ORNITH_SHARD_BYTES/
  ORNITH_TOTAL_BYTES; INNER_IDS 4->5, INNER_MATRIX_VARS +n, INNER_PROFILE_FILES
  +ornith. No wave-loader law amendment was needed (growth-only chain).
- evidence/strata-peers-expected.yaml: models_allowed 4->5 (+ the frozen id),
  models_states appended (C09-landed state; the monotone chain holds — C09
  grows, no law change).
- test_catalog_contract.py: CF86_NEW_CATALOG_IDS 4->5, CF86_TRIO_IDS 2->3
  (+ornith; trio grep 3/3 per the chunk), trio-scope guard literal re-pinned,
  **absence->presence flip**: test_c05_ornith_strata_id_absent_everywhere ->
  test_c05_ornith_strata_id_present_only_where_it_should_be (teeth both ways:
  no-hits reds, phantom-home reds, ladder-survival leg, peers-route leg).
- test_strata_thin_init.py: STRATA_QUANTS literal "q3,orca,q4" -> "q3,orca,q4,orn".
- test_strata_q4_rung.py: test_c06_matrix_alternatives_over_all_four_arenas ->
  ..._over_the_full_arena_set (name follows the table, not the era); peers
  literal grown to the five-id wave; header cross-ref re-pointed at the new
  presence arm.
- test_strata_c08_rung_shifts.py: C08_PEERS_ORDER -> FINAL_PEERS_ORDER (five
  ids); test_c08_sets_main_expression_is_the_shrunk_alternation_literal ->
  ..._current_alternation_literal ("(p | s | o | q | n)");
  test_c08_service_env_and_peers_shrink_to_the_three_token_state ->
  ..._track_the_current_wave_state (four-token env + five-id peers; the swept-
  token ABSENCE half stays permanent); test_c08_catalog_wave_tables_shrink_with_
  the_sweep successor arm: trio SIZE check relaxed to Strata-projection + head==
  orca + ABL-absence (the sweep halves stay permanent, the size is a wave
  companion — the exact trio literal is now held by test_c05_trio_scope_is_
  strata_ids_only).
- test_strata_image_fetch.py: byte_pins era law 3->6 literals + two Σ totals
  (orca trio + ornith trio, two named totals); env_contract law gains the
  `[ "$FAM" = orn ]` pseudo-family presence.
- containers/strata/tests/test_dockerfile.py: STRATA_VERSION 0.2.8->0.2.9,
  FLAVOR_PINS digests -> the R5 [C2] pair verbatim, ENGINE_VERSION 0.1.54->
  0.1.55, STALE_STRATA_TAGS +0.2.8, STALE_ENGINE_VERSION 0.1.52->0.1.54.
- gates: gate.sh t14 + services/gpu-ai admit literal `containers/strata/carry/
  ornith-q36.patch` (note added); rulesync-surface.sh c8 admit same literal +
  TWO new negative probes (containers/strata/carry/ornith-strata-fixups.patch —
  a second patch file stays out; containers/gemma/serve.Dockerfile — sibling
  images stay out); agents-md.sh c7 admit same literal.

NOT flipped (deliberate, by name): the §9.16 strix era-2 tether arms
(test_strata_strix.py re-pin fixtures vs 0.1.54) stay green THIS round and
redden at dev's 0.1.55 landing — the era-3 capture pairs with that landing per
the chunk Tests note ("strix 0.1.55 arms flip only at dev, paired"), in the
C09-LANDING test round. No doc-red arms: the host-prep note wording is not in
C09's Files in scope, so authoring a red there would invent scope. The outer
CF86_MATRIX_VARS/CF86_SET_ADDITIONS tables (flashnext matrices) are untouched —
inner-letter growth rides the strata INNER tables + the arena combo laws.

Law-design fixes caught by probes (law fixed, never the doc/driver):
1. cp -a sync-list per-entry regex: `(^|[\s/"'])tools([\s"'/]|$)` missed
   `tools;` (semicolon not in the class) -> word-boundary form `(?<!\w)e\b`.
2. Marker laws were literal-grepped; the C01 marker-law shape (variable-
   extracted, accepts printf > "$VAR") is what a real driver writes — both
   migration arms rewritten to extract the marker var and match through it.
3. Presence arm render leg: Strata arenas NEVER enter the outer models map (they
   route via peers.strata.models, same posture as orca/q4) — the leg was reading
   the wrong surface; rewritten against the peer route.
4. NEW CHART-SIDE TRAP, probe-caught (G/H): helm's YAML-1.1 parser resolves a
   BARE matrix letter `n:` to the boolean False — an unquoted `n: ornith-...`
   renders vars {"false": ...} and sets.main "(... | n)" fails to resolve at
   RUNTIME, not just in the test reader. The matrix arm now pins the quoted
   `"n": <id>` form directly (bare `n:` reddens naming the hazard); a testlib
   normalizer that would have hidden this was written and REVERTED.

Probes (file copies to /tmp/opencode, restored, diffs clean): patch 3-hunk drift
-> count law red, content arms green on good constants; #3574 per-hunk comment
teeth; c8 admit rc 0 with the untracked patch present (admit positive) and the
two negative probes green; migration law A-satisfiability (correctly ordered
synthetic block -> all five laws green), B early-marker write -> ordering law red
with the line numbers, C1 bare `rm -rf "$SRC"` red, C2 `rm -rf "$SRC/Strata-data"`
red; presence arm D phantom-home red / E no-hits red / H2 satisfaction green
(chart+services injection only); F1 co-load `(p q n | s | o)` -> arena combo law
AND the q4 cross-file alternation law both red; F2b well-shaped synthetic with a
SMUGGLED --conversation-cache-mib -> exactly the two smuggle arms red, 9
satisfaction arms green; J six-literal byte_pins -> carry Σ arm + image_fetch era
arm both green, J2 Σ comment off-by-one -> carry Σ leg red. Probe-anchor slips
caught BEFORE mutation: a `set -u` anchor (the driver line is `set -eu`), a
4-space arena injection (models keys are 6-space), an ambiguous template
`{{- end -}}` anchor — helper asserts fired, nothing mutated; and the final
per-file recount initially mis-ran WITHOUT `PATH=$HOME/.local/bin` (the AGENTS.md
recipe — helm-guarded arms skipped instead of running; re-ran green-of-green).

Posture (final, this round): per-file carry 16F/1P/1S (the P = the never_deletes
negative, green before dev BY DESIGN; the S = the live arm), arena 11F, catalog
3F, q4 2F, c08 2F, thin_init 1F, image_fetch 2F, wiring/orca/strix/parity/blast/
runbook all green; FULL plain 37F/369P/9S, armed 37F/378P/0S (live arms green
armed: the ungated premise holds today); containers 7F/17P; gates 19/22/9/15 rc
0 on the dirty tree; aislop ci --changes 0 errors/0 warnings over 64 files.

Expected red dev clears at C09 landing: **44 = 37 charts + 7 containers**, every
red C09-named (designed), zero accidental. Plus the §9.16 strix tether reddening
at dev's 0.1.55 landing (era-3 capture is the LANDING test round's job, paired).
The dev-round gate rides the q36 surface arms: dev records the setup.py@v0.2.9 +
engine.hpp read in commands_run; legitimate surface additions come back through
this test session for a re-pin, never a dev edit of the arena file. No commits
this round (landing stays user-owned); STATE.json untouched.

### 9.20 C09-landing round — two unsatisfiable-law repairs + the era-3 strix capture (2026-10-31)

C09 dev landed DONE_WITH_CONCERNS (tree dirty: 8 modified + the carry/ dir).
Landing posture measured first: 6 reds = the two laws unsatisfiable AS AUTHORED
(both test-side, dev correctly froze — §9.19 authoring bugs) + the four strix
tether arms the §9.16 pre-announcement said would redden at the 0.1.55 landing
(and they reddened exactly as designed: orca + q4 byte-freeze arms, the strix
ties-to-halo-root arm, the thin_init era-pin arm).

Repair ledger BY NAME:
1. test_strata_c09_ornith_carry.py::test_c09_carry_patch_exists_with_exactly_
   two_hunks — the §9.19 hunk-header regex `^@@\s+-\d+(?:,\d+)?\s+\d+...`
   omitted the `+c,d` side and therefore matched NO real unified-diff hunk.
   The landed patch (git-generated against v0.2.9) carries exactly 2 headers
   `@@ -15,8 +15,10 @@` / `@@ -846,10 +846,12 @@`; the old pattern counted 0
   and the arm failed for the wrong reason. **Post-mortem, the sharper lesson:
   the §9.19 3-hunk drift probe DID fire, but its message read "0 hunks" and I
   read it as drift teeth — a vacuous law wearing teeth.** Regex-shape laws on
   absent artifacts must be run against a REAL reference artifact (a git-
   generated diff here) before authoring, not only against self-authored
   synthetics. Repaired regex: `^@@ -\d+(?:,\d+)? \+\d+(?:,\d+)? @@.*$`; the
   EXACTLY-2 law is kept, and dev's hunk-2 technique (X(12) added in BOTH
   #ifdef branches inside one hunk, because setup.py compiles
   -DSTRATA_Q6K_EXPERTS=ON and the bare branch must not drift) is legitimate
   and preserves the count — the law pins the count, the content arms
   (`+X(12)` per hunk window) stay satisfied.
2. test_strata_c08_rung_shifts.py::test_c08_byte_pins_env_carries_the_three_
   iq4_xs_literals_and_sum — its EXACT-SET half (literals == the orca trio)
   is mutually unsatisfiable with the image_fetch era arm (EXACT-6 since
   C09 sanctions +3 orn literals; that arm is the era's whole-set law and
   stays untouched). Repaired to era-invariant form: swept-literal absences
   (permanent), the trio's own NAME=size assignments, the Σ 97473155200
   comment, and a NEW arithmetic identity (the trio members sum to their own
   Σ — the same anti-slip law the carry file's orn arm carries, no blending:
   each era law owns its trio, the era arm owns the set).
3. Era-3 STRIX TETHER CAPTURE (the §9.16 pre-announcement; class: sanctioned
   engine-root re-pin, precedent C07 era-2):
   - delta verified PROGRAMMATICALLY BEFORE re-capture: render vs era-2
     fixture — of the 13 keys exactly {exe, lib_dirs} moved, each only in the
     version segment (0.1.54→0.1.55 halo); double-capture determinism clean.
   - evidence/strata-profiles-c09-repin/ added: fixture (sha256
     b0a35bcd95ecfb0ecfa1a8be3ec6a5a4e5866ae7bfe4bd8cc71af0e1bc45d89d) +
     PROVENANCE.md carrying the 3-row era chain and both delta paragraphs.
   - strata_testlib.PROFILE_FIXTURE_ERA: strix -> "strata-profiles-c09-repin"
     (primary stays pre-cf-86 — re-verified: version-free claim-compiled root,
     zero changed keys).
   - test_strata_strix.py::test_c07_strix_fixture_era_delta_is_only_the_
     engine_root_pair rewritten as a CHAIN guard: each era pins its captured
     root (0.1.52/0.1.54/0.1.55) and every ADJACENT delta == exactly
     {exe, lib_dirs}; no re-pin era dir may grow a primary file.
   - test_strata_thin_init.py::test_c07_strix_packaged_engine_legs_move_to_the_
     re_pinned_build re-pinned to the 0.1.55 era; the stale-pin negative now
     covers BOTH retired eras (0.1.52/0.1.54) in executable strix lines.
   - The other three tether arms (orca/q4 byte-freeze, ties-to-halo-root) are
     era-map consumers and turned green with the map move — verified against
     the Dockerfile: ONE halo label 0.1.55 (COPY + `test -x`), rx9070 too, and
     the README ledger pairs the [C2] digests with the 0.1.55 exe rows
     (containers three-surface arm green, 24P).

Probe record (file copies to /tmp/opencode, fresh backups — last round's
v.bak predates the C09 dev round and was NOT reused): P1a synthetic 3rd hunk
-> count law red with 3; P1b malformed header (the `+` removed) -> red with 1
(proves the repaired regex is non-vacuous BOTH directions); P2 orca literal
off-by-one -> presence half red; P2b trio value duplicated (presence green) ->
the new Σ identity reds ("sum to 105444159456"); P3 era-3 fixture exe tampered
-> chain guard red naming era 3; P4 strix exe held at 0.1.54 -> thin_init era
law red. All mutated files diffed clean after restore.

Posture (the pre-announced zero-red landing, computed): FULL plain **0F/406P/
9S**, FULL armed **0F/415P** (live arms green armed: the ungated ornith tree
still matches the pins), containers 24P, guards 19/22/9/15 rc 0 on the dev-
round dirty tree — the §9.19 admits already cover the landed carry patch +
README rows, no third-occurrence extend was needed. aislop ci --changes: 0/0
over 64 files. All 44 §9.19 designed-reds are cleared by dev's landed
artifacts; the two test-side unsatisfiables are repaired; the four §9.16
tethers are era-advanced, not weakened.

No commits; STATE.json untouched. Landing (commit of dev round + this round)
stays coord/user-owned.

### 9.21 FINAL3 round-3 law closes — presence home, four-surface label law, runbook pin law (2026-10-31)

REVIEW-FINAL3-2026-10-31.md §6/§7 routed three record/docs defects; dev's docs round
landed uncommitted (chart README 0.1.55 rows + five-id inner table; host-prep note
runbook rewrite). This round closes the test-surface obligations by name:

1. **The named red** — `test_catalog_contract.py::test_c05_ornith_strata_id_present_only_
   where_it_should_be`: `allowed_homes` widened to three surfaces, adding
   `charts/llama-swap/README.md` (the mandated five-id inner-models table is the §9.15
   presence-era roster row — operators read the chart README as truth). Negative teeth
   unchanged: any other live_code_grep hit is a phantom home.
2. **Label law widened to FOUR surfaces** — renamed
   `test_dockerfile.py::test_c07_engine_package_labels_are_one_fact_across_four_surfaces`
   (was `_three_surfaces`); `charts/llama-swap/README.md`'s engine-exe table joins the
   Dockerfile, the containers README and the chart's values.yaml strix profile. Pair-
   expected like the other prose surfaces; values.yaml stays the halo-only surface.
   This is the FINAL3 §2 drift root cause pinned as law: a stale label in the table
   operators read reddens the suite. The era-2 (C07) PROVENANCE keeps the OLD arm name —
   frozen history; era-3's PROVENANCE carries the new name plus the rename note.
3. **NEW runbook pin law** — `test_strata_runbook.py::test_c09_runbook_alternation_ties_
   to_the_rendered_sets_main`: the note carries the strata matrix alternation TWICE
   (§3.8 preload warning, §4 RAM law); the regex finds exactly-2 lowercase-pipe-
   alternations and each must equal the rendered sets.main `(p | s | o | q | n)`. The
   count==2 half reddens if a docs rewrite silently drops an anchor — the §3.8 text
   pre-declared this law ("that string is the alternation the runbook pin law ties to
   the live render"), so values edits and docs lines must land together.
4. **Peers-evidence header era-honest rewrite** (`evidence/strata-peers-expected.yaml`
   header prose only — chain data untouched, its states already end at five): the C01/
   C02/C06/C09 growth chain named; `models_states` = APPEND-ONLY history (six states, the
   C08 sweep the one sanctioned shrink); `models_allowed` = the CURRENT ruled set — five
   served ids since C09.
5. **Carry-over wording** (era-honest labels, no law weakened):
   - `test_strata_c09_ornith_carry.py` hunk-2 docstring: Q3_K_M → **Q4_K (fmt 12)**,
     routed downs ∈ {Q4_K(12), Q5_K(13)}, no Q3_K anywhere — the r1-finding-1 correction
     the landing commit carried in the patch/values prose. (`chunks/C09.md` still says
     Q3_K_M in its prose — coord/plan surface, not mine.)
   - `strata_testlib.py` DSL comment + `test_strata_strix.py::test_c01_strix_matrix_
     alternation_never_co_loads` docstring: era-LABELLED — the era-1 `(p | s)` founding-
     pair check stays what the arm is; today's five-letter alternation's all-arenas law
     lives in `test_strata_c09_ornith_arena.py::test_c09_alternation_expands_five_arenas_
     and_ornith_only_swaps` (verified before deciding: that arm already enforces ≤1 arena
     per combo AND all-five reachable, so no substance gap exists to widen into).

Probe record (fresh file copies to /tmp/opencode — the previous round's backups were NOT
reused): P-A stray `ornith-1.5-122b-strata` needle appended to
`.github/workflows/aislop.yaml` -> presence arm red NAMING the stray file; P-B
0.1.55→0.1.56 halo label in the chart README -> four-surface arm red naming
"chart README engine labels … lack …"; P-C §4 anchor shortened to `(p | s | o | q)` ->
runbook law red ("drifted from the rendered sets.main"); P-C2 a docs rewrite dropping the
§3.8 anchor -> the count half red ("want exactly 2", 1 found). All mutated files diffed
clean after restore.

Posture truth (measured, both envs, after 1–4 landed): FULL plain **0F / 407P / 9S**,
FULL armed (`RUN_HF_CHECK=1 RUN_FLAG_AUDIT=1`) **0F / 416P / 0S** — both exactly +1
against the FINAL3 §1 pair (406/415): the runbook pin arm is NEW. 9 plain skips unchanged
and named (7× RUN_HF_CHECK + RUN_FLAG_AUDIT); containers 24P (the rename is not an
addition); guards rulesync-surface 19 / gate 22 / agents-md 9 / agent-perms 15 all rc 0 ON
THE DIRTY TREE incl. dev's docs round — the three §9.19 admit files already carry
`.agents/notes/strata-host-prep-gpu-ai.md` and `charts/llama-swap/README.md`, no extend
was needed; `aislop ci --changes` 0 errors / 0 warnings over 64 files.

No commits; STATE.json untouched. Everything (dev docs round + this round) lands via
coord.

### 9.22 first-boot defect round — dangling claim-venv python across image swaps (2026-10-31)

Pod log (gpu-ai-llama-swap-strata, first boot on the merged 0.2.9 image): migration
fired correctly, then `line 92: /models/strata/Strata/.venv/bin/python: not found`.
Root cause: the claim venv's `bin/python` is a symlink into the *provisioning* image's
interpreter — an image swap can dangle it while wheel-installed `cmake`/`ninja` binaries
keep working; setup.sh never re-runs on a marker-provisioned claim, so nothing rebuilds
it. The C09 migration (written before that world existed) shelled the claim venv python
unguarded for BUILD.json metadata; the download-step guards (207/291) would fail next
boot on the same claim.

Fix (branch `bug-strata-claim-venv-heal` off main): (1) `find_python3()` resolver
(PATH python3, then terminal candidates — now the single home for that list); (2)
migration HEALS the venv when `! -x .venv/bin/python` and the image interpreter's minor
matches the venv's `lib/pythonX.Y/site-packages` — `ln -sfn` on python+python3 only,
venv content untouched (data-state law intact); (3) `$PY` = healed venv python else
image python, fail-loud when neither; metadata reads go through `$PY`.
New law arm `test_c09_migration_heals_a_claim_venv_whose_python_dangles_at_the_image`
(one-executable-home for the candidate list, executable-test heal, both symlinks,
minor gate, bare-venv-`-c` reads forbidden, $PY resolution present). Behaviour proven
by extraction harnesses run from the real script text: main path (dangling → re-pointed
→ ARCHS/LIBDIRS read clean, rc 0) and minor-mismatch fallback (no heal, image python
carries the reads, rc 0). Posture: carry file 18P+1S, FULL 408P/9S/0F, containers 24P,
lint + both renders pass.

Pre-existing, NOT this round: `gate.sh` t17[C03] (`.rulesync/subagents/agent-coord.md`
coord-family contract) is FLAKY on `origin/main` itself — reproduced failing in a fresh
detached origin/main worktree with clean /tmp/opencode, and observed passing once
unproven-repeatably elsewhere. Same-check `coord-inwork` i4 and the `validation-fix`
cascade fail identically on pristine origin/main. A nondeterministic gate is a louder
problem than a red one: own debug card recommended.

### 9.23 migration sync allowlist → denylist (2026-10-31 second boot finding)

The venv-heal fix worked — the pod got past line 92 and died deeper: cmake
configure "Cannot find source file: tests/hip/gdn_stage_bench.cpp" (verified
v0.2.9 CMakeLists:1081 upstream, HIP-gated block). The migration synced a
hard-coded SOURCE allowlist (src/include/cmake/tools/setup.*/CMakeLists) and
left the claim's stale `tests/` under the new CMakeLists — the allowlist
stale-mates the moment upstream adds a build input, which is exactly what
0.2.9 did (gfx12 chunked-DeltaNet benches).

Driver law changed: the migration now enumerates the IMAGE tree and skips the
claim's CLOSED data state — `data|Strata-data|third_party|engine|build-hip`
(denylist, dotfiles-by-glob) — with third_party still merging after the loop.
The law arm `test_c09_migration_syncs_image_tree_except_claim_data_state`
replaces the source-only arm (old `SYNC_SOURCES` constant retired as dead);
the skip-set string is pinned literally so any change is a visible contract
change. Behaviour proven by extraction harness (real loop lines, fake
claim/image trees): new tests/ synced, CMakeLists replaced, stale tests/
removed, data/expert-profile.bin preserved with the image's data/seed NOT
copied, third_party merged both ways, markers/engine/.venv/run-configs/
build-hip untouched, dotfiles not synced. Posture: carry 18P/1S, FULL
408P/9S/0F, containers 24P, guards rc 0, sh/dash -n clean.

### 9.24 prompt-rate round — T0 measurement env + T3 chunk cap + the primary's era move (2026-11-01)

Owner ruling U13 ("go for T0 and T3") after RESEARCH R6. Suite shape per the
round's own contract: one-line renders + one narrow era move, no envelope
changes anywhere.

- **T0 arm (new):** `test_strata_config_schema.py::test_t0_request_lines_on_every_arena_model_env`
  asserts `STRATA_REQUEST_LINES=1` (`strata_testlib.REQUEST_LINES_ENV`) on all
  FIVE arena model envs and that the primary's profile-layer `env` stays `{}`.
  Why all five: an unattributable rate is how the ~500-vs-2,800 confusion
  started, and the alternation ping-pongs arenas inside one pod. The constant
  lives in the lib so the chart and the arm cannot drift apart.
- **T3 re-pin:** `strata_testlib.PRIMARY_REQUIRED_PAIRS` — `("--prefill",
  "auto")` → `("--prefill", "auto:32768")`, comment carries the citation (bare
  `auto` = 16,384 on gfx12; PR #3636 ran this node class at 32,768; strix row
  +23% @74K; >8,192 exact on gfx12 → rate knob, no numerics cost).
- **Primary era move (the delicate half):** `PROFILE_FIXTURE_ERA` primary →
  `strata-profiles-t03-repin` (fixture sha256 `ce1f66a8…`, PROVENANCE.md
  carries the 2-row chain, the encoding round-trip proof and the delta
  paragraph). Capture was verified BEFORE writing: format reproduced era-1
  byte-for-byte, delta == exactly `["args"]`, double-capture deterministic.
- **New guard, written to CLOSE a hole rather than widen one:**
  `test_strata_strix.py::test_t03_primary_fixture_era_delta_is_only_the_prefill_line`
  pins the era-1→era-2 delta to one key, one flag, one value pair, asserts
  args *membership* is unchanged (a cap is a value edit, not a flag edit),
  re-asserts the U12 envelope trio unmoved, and keeps profile `env == {}`. Any
  second change riding this era goes red. The existing engine-re-pin assert
  (primary file forbidden in `c07-repin`/`c09-repin`) is left intact — the
  two laws are different: an ENGINE re-pin may not move the primary's era at
  all; an OWNER-RULED posture change may, through its own era dir + chain arm.
- **Not shipped, deliberately, so they stay open menu items:** T2 (`--ple-io
  mmap`, conditional on the T1 `PLE on …` read — and R6 found the q4 comment's
  "default is file/mmap" claim conflicting with the v0.2.9 auto-RAM-else-direct
  policy, which only the node can settle), T4 (ornith chunk 4096, VRAM-tight
  post-U12.2), T5/T6/T7 (`STRATA_MMQ_KQ`/`STRATA_PF_FUSED`/`STRATA_SELECT_WMMA`
  on q4/orca), T8 (hipBLASLt table — the venv wheel is 1.2.0-class, expected
  0–3%, so skip unless a startup line contradicts). No arm was written for a
  flag that is not shipped; the on-target `--plan`/startup reads decide those.

### 9.25 U14 envelope round — cgroup 116Gi, flagship cap 110592, era-3 primary capture (2026-11-01)

Owner ruling U14 after the post-U13 on-target read. Two shipped values, one
new era, one amended law, one retirement.

- **Shipped:** pod `limits.memory 116Gi` (was 108Gi) and primary
  `--memory-limit-mib 110592` (was 92160 — the rung's own term-sums are
  ~91.84 GiB, so it had never fit). q4 103680 and orca 92160 do NOT move: caps
  are per-rung, and neither was bumping against the ceiling. `requests` stay
  64Gi (scheduler packing is not what bounds a pinned arena; the cgroup is).
- **Primary era chain, now three deep:** `strata-profiles-pre-cf86` →
  `strata-profiles-t03-repin` (U13, `--prefill`) → `strata-profiles-u14-repin`
  (U14, `--memory-limit-mib`, sha256 `f1a8d6c8…`). Delta verified BEFORE
  re-capture: changed keys == `["args"]`, args membership unchanged, exactly
  one flag value moved, `env` still `{}`; encoding re-validated by reproducing
  era 2 byte-for-byte. `PROFILE_FIXTURE_ERA` points at era 3.
- **Law widened, not weakened:** `test_t03_primary_fixture_era_delta_is_only_the_prefill_line`
  is replaced by `test_primary_fixture_era_chain_is_one_owner_ruled_flag_per_step`
  — every ADJACENT era step must be args-only, membership-identical, and
  exactly ONE flag, with conv-cache/KV/max-context never riding an unrelated
  step; plus the captured era must be the one the map points at, and the newest
  cap must fit the shipped cgroup. Two eras each moving one owner-ruled flag is
  still a law; a third riding a second flag is red.
- **Envelope-identity law amended a second time, explicitly:**
  `test_strata_orca_rung.py::test_c02_four_profiles_and_orca_shape` no longer
  mirrors the primary's `--memory-limit-mib` (it pins orca at 92160 instead).
  The original C02 shape assumed one shared memory declaration; U14 broke that
  assumption on purpose, and silent mirroring would have handed orca ~20 GiB of
  budget nobody ruled. `--kv-resident` / `--conversation-cache-slots` /
  `--max-context` / `--kv` keep mirroring; conv-cache stays the pre-existing
  sanctioned exception.
- **Per-rung pins now asserted in two places:** `test_strata_render.py::test_c01_memory_cgroup_and_engine_cap`
  stopped carrying a pair TABLE (the `96Gi ↔ 92160` / `cgroup ↔ q4-cap` shape
  implied one binding pair for the whole pod) and now asserts the shipped
  cgroup equality plus each rung's own cap (`110592` / `103680` / `92160`) and
  the ≤-cgroup derivation. `test_c06_cgroup_108gi_and_engine_cap_lockstep` is
  now `…_116gi_…`, deriving its ceiling from the shipped limit rather than a
  literal. `strata_testlib` renamed the constant to `STRATA_CGROUP_LIMIT`
  (pod-level) with `Q4_CGROUP_LIMIT` kept as a deprecated alias, and added
  `PRIMARY_MEMORY_LIMIT_MIB`.
- **Doc law followed the numbers, not the arm:** DOC_PAIRS now requires
  `116Gi ↔ 110592`, `116Gi ↔ 103680` and the original `96Gi ↔ 92160` shape in
  BOTH docs (either word order — the docs state them differently — inside
  period-free windows). The README regained its explicit doctrine sentence
  ("the cgroup is the pod's, the cap belongs to whichever arena is loaded"),
  which a rewrite had dropped; the arm caught it and the arm was right.
- **Retired, with evidence, so it is not re-litigated:** `--ple-io mmap` (R6's
  T2). First-boot read: PLE resolved **direct** with the engine's own probe at
  120,960 rows/s against a 15,000 warning line — no deficit to buy back — and
  mmap's ~26.8 GiB of page cache would land in the cgroup whose room U14 is
  buying for parking. `--ple-io ram` remains negative-pinned (2026-10-29 OOM).
- **Still open, deliberately not in this round:** the chunk A/B (T3's 9.80 GiB
  expert-cache borrow, 726–844 MiB VRAM free — the small-burst candidate), T5
  `STRATA_MMQ_KQ=1` (upstream speed unmeasured on AMD), T6 orca fusion, T7
  `SELECT_WMMA` parity, T4 ornith chunk 4096, and the strix/ornith `--plan`
  finalizations. No arm was written for a value that is not shipped.

### 9.26 U15 zero-preload round — constant flip, golden re-pin, and the carve-out coupling (2026-11-02)

Owner ruling: nothing may preload; the pod boots at 0 RAM so either engine can
be called first.

- `llama_swap_testlib.C04_PRELOAD_PINNED` → `[]`. It is the single source for
  the preload VALUE, asserted by `test_new_roster::test_c04_1_no_new_model_preloaded`,
  `test_heretic_rungs_27b::test_c04_no_preload_and_no_models_layer_entry` and
  `test_heretic_rungs_flashnext::test_c03_no_preload_and_no_models_layer_override`,
  so the flip lands in all three at once and each still fails if a model is ever
  added back. `hooks` must remain a dict (test_config_schema arm), so the block
  is kept with an empty list, not deleted.
- `golden/gpu-ai.config.yaml` re-pinned to `preload: []` with a header entry.
  Why the golden may move here and the frozen baseline may not: the golden is the
  maintained expectation and its own header already carries the 2026-10-29
  preload re-pin (q8 dropped) — same fixture, same ritual, same reason.
  `evidence/flashnext-pre-chunk-baseline/` stays byte-frozen: it is history, and
  the arm that reads it now scopes the one key that history legitimately changed.
- **Carve-out coupling (the trap this round hit):**
  `_cf77_peers_carved` returns False if ANY key outside models/macros/peers/
  matrix differs, so editing `hooks.preload` revoked the cf-77 peers carve-out
  and the test reported *"peers delta present but NOT the pinned cf-77 evidence
  shape"* — a red that misattributes an authorized change to an unauthorized
  one. Fixed with `_hooks_scoped`, applied to BOTH the carve-out's `others`
  check and the arm's own baseline diff (the arm's message had always claimed
  "hooks.preload is off-scope"; the code hadn't implemented its own scope).
  Scope is exactly `hooks.on_startup.preload`. Probes confirm a new hook type or
  an `on_startup.profile` still diverges. Declared limitation of the scope rule:
  a hooks block that is ABSENT on one side and a block containing nothing but
  `preload` on the other both normalize to `{}`, so that one shape is invisible
  to the baseline diff — covered instead by `test_config_schema::test_c02_macros_
  matrix_hooks_stay_top_level_single_source` (hooks must be a dict in the gpu-ai
  overlay) and by the C04 preload pins. The
  peers shape is still validated against the evidence file, never a copy.
- Division of labour preserved: preload legality lives in the C04 pins, peers
  exactness lives in the evidence file, matrix growth lives in
  `_cf86_matrix_violations`. Nothing new was added; one stated scope was finally
  implemented.

### 9.27 2026-11-10 envelope round — cgroup 116→110Gi, MALLOC_MMAP_THRESHOLD_ on all five arenas; parallel 4→2 + concurrencyLimit 1 reverted same day by owner ruling (2026-11-10)

Owner-approved envelope repair after the same-day q4 SystemOOM crashloop
(11 container restarts, node MemAvailable bottoming at 0.7 GiB, collateral
harvest of metrics-server / argocd / alloy / toolhive): the 116Gi cgroup plus
the measured ~7-8 GiB node floor exceeded the 125.1 GiB node, so the NODE died
before the container could. Amplifier: Strata #5697 (open) — evicted
conversation-cache parks stay in the glibc heap, so the engine's RAM admission
gate refuses forever and MemAvailable never recovers. Records:
`.agents/plans/2026-11-10-debug-strata-q4-oom-crashloop.md` +
`.agents/plans/2026-11-10-research-strata-q3-q4-rungs.md`.

- **Shipped:** pod `limits.memory 110Gi` (was 116Gi; NO cap moved — 110592
  primary / 103680 q4 / 92160 orca all stay inside), q4 profile
  `parallel 4 -> 2` (full-262k KV worst case 13.4 -> 6.7 GiB; the kill shape
  was two concurrent ~99k prefills), q4 model `concurrencyLimit: 1`
  (llama-swap answers HTTP 429 immediately beyond the limit — it never
  queues), and `MALLOC_MMAP_THRESHOLD_=1048576` on all five arena model envs
  (the #5697 workaround: mmap-backed large allocations are returnable on
  free). The other four rungs are otherwise untouched.
- **Re-pins:** `STRATA_CGROUP_LIMIT` 116Gi -> 110Gi (the `Q4_CGROUP_LIMIT`
  alias stays); `test_c06_cgroup_108gi_and_engine_cap_lockstep` checks the
  cap inside the 110Gi ceiling; `test_c06_profile_shape_and_ud_q4_k_xl_paths`
  drops `parallel` from the byte-identical-to-primary loop (the q4 arena now
  legitimately diverges there) and pins the new value; DOC_PAIRS re-pins the
  shipped pairs to `110Gi ↔ 110592` and `103680 ↔ 110Gi` in both docs (the
  116Gi history sentences stay as records); the test_strata_render cgroup
  chain grows one step. New testlib constants `MALLOC_MMAP_ENV`,
  `Q4_CONCURRENCY_LIMIT`, `Q4_PARALLEL`; new arms
  `test_2026_11_10_q4_single_flight_and_halved_parallel` and
  `test_2026_11_10_malloc_mmap_threshold_on_every_arena_env`.
- **kv-resident comment law corrected (values comments only; NO flag value
  moved):** `--kv-resident 32768` is a VRAM cell window (32,768 KV cells per
  QSA layer, ~0.4 GiB VRAM/slot), not a host-RAM budget; host-RAM KV costs
  context × 13,728 B per slot regardless (int8: 13 KV-bearing layers ×
  1,056 B), so the budgets' counted ~13 GiB worst-case 4-slot KV is 13.4 GiB
  derived (4 × 262,144 × 13,728 B).
- **Goldens unaffected:** the goldens capture the OUTER llama-swap config,
  where the strata arenas appear only as the `peers.strata.models` list; this
  round's keys (model env, concurrencyLimit, profile parallel, pod limit)
  render inside the `strata-config` / `strata-profile` ConfigMaps and the
  strata Deployment, which the parity suite proves leave the goldens
  byte-identical.
- **Same-day OWNER RULING reverted two of the four levers** (parallel +
  concurrencyLimit), with the regression risk explicitly presented and
  accepted — a ruling, not an accident: q4 keeps `parallel 4` and NO
  `concurrencyLimit`; the suite reflects that as the restored
  byte-identical-to-primary loop and the new negative arm
  `test_2026_11_10_q4_carries_no_concurrency_limit` (the `Q4_PARALLEL` /
  `Q4_CONCURRENCY_LIMIT` constants went back out with the revert). The
  retained 2026-11-10 protections are the 110Gi cgroup (the container dies
  before the node) + `MALLOC_MMAP_THRESHOLD_` (#5697) + the
  serialized-deep-prompts traffic law; the two-concurrent-deep-prefill shape
  is accepted risk — it can recur, and what changes is that the kill stays
  inside the container instead of a node-wide SystemOOM harvest. Everything
  else in this section ships unchanged.

## 10. cf-105 C03 — gpu-ai golden re-capture note (dev session, 2026-11-05)

`golden/gpu-ai.config.yaml` re-captured per the §1 command pattern (extract the
`services/gpu-ai/prod/values.yaml` `llama-swap:` subtree → `helm template
llama-swap charts/llama-swap -f <subtree> --set domain=spencerslab.com --set
clusterName=gpu-ai --set bitwardenIds.hf-token=test-uuid --show-only
templates/configmap-llama-swap.yaml` → `.data["config.yaml"]` verbatim; helm
v3.16.4, app-template 5.0.1). Reason = cf-105 C03: the `peers.vllm` block
changed the rendered gpu-ai llama-swap config (T4's re-capture obligation).
Captured at branch tip `925a2c62b` (C02 commit; the C03 edit uncommitted in
the tree at capture time). Sizes: gpu-ai 33688 B → 39159 B (60 models, 2
peers: strata + vllm). The gpu-cluster golden is UNTOUCHED (the block is
gpu-ai-only; T3's hold bar).

The re-capture is a FULL §1 capture, not a one-block append: the committed
golden was stale — its last full capture predates the strata peer and the
cf-86 catalog growth (its U15-era re-pin was an in-place `preload: []` flip +
header comment, not a §1 re-capture). The stale body is exactly what T4's
"pre-C03 catalog drift" named. Fidelity: the post-C03 render differs from the
pre-C03 render by EXACTLY the added `peers.vllm` block (10-line diff, all
additions — verified before capture). The §9.26 column-0 preload-ruling
annotation (8 lines, 2026-10-29 + 2026-11-02) is preserved verbatim at its
anchor — T4 exempts exactly that layer; indented `#` lines are block-scalar
macro CONTENT and are byte-pinned as data.

Posture at handoff (re-verified 2026-11-05, fresh runs): `test_vllm_peer.py`
T1–T4 all green (5 tests). Full suite at the C03 base `925a2c62b`: 410
passed / 9 skipped / 0 failed. With the C03 change in the tree: 6 failed /
409 passed / 9 skipped. All six reds are pre-existing arms whose pins
predate this capture — test-session-owned re-pins, none a dev
implementation fault:

1. `test_config_parity.py::test_c02_2_config_layer_macros_matrix_hooks_scalars[gpu-ai]`
   — fails inside `_assert_strata_peers` at `assert set(peers) == {"strata"}`:
   the vllm peer makes it `{strata, vllm}`. Peer-set re-pin (cf-86's peer
   wave-law precedent applies).
2. `test_config_parity.py::test_repl_tables_match_frozen_decisions` —
   "a cf-86 rung predates the goldens": `CF86_NEW_IDS`
   ({qwen3.8-flash-next-heretic-q4, qwen38-heretic}) is now inside the
   re-captured golden. Era-chain re-pin; the CATALOG identity (golden-union
   − REMOVED + C04-new + CF86-new == CATALOG) still holds against the
   re-captured body.
3. `test_config_parity.py::test_c02_3_golden_baselines_match_plan_inventory`
   — fails at `assert ai_ids == gpu_ids | set(L.GPUAI_LOCAL_IDS)`: that
   union law was calibrated pre-cf-86 (55 IDs); the re-captured golden is
   the full 60-ID catalog (the cf-86 rungs are the extras). Era-chain
   re-pin.
4. `test_flashnext_blast_radius.py::test_c03_ac2_matrix_hooks_scalars_identical`
   — the non-models-surface carve-out pins the cf-77 evidence shape; the
   peers delta is now `None -> {strata, vllm}`, which its own message
   declares NOT the pinned shape and routes through the test session.
   Evidence re-pin.
5. `test_strata_wiring.py::test_c03_extract_and_render_yields_on_shape_keyless`
   — single-peer pin `set(cfg["peers"]) == {S.PEER_NAME}`; now 2 peers.
   Peer-set re-pin.
6. `test_catalog_contract.py::test_c05_no_phantom_catalog_entries` — the
   no-phantom allowlist does not admit the two new C03 catalog rows
   (`qwen3.8-27b-vllm` is served via the vllm peer; `-urgent` is a class
   alias of the same wire ID). Allowlist re-pin.

The 9 skips are the standing RUN_HF_CHECK / RUN_FLAG_AUDIT evidence gates
(unchanged at base). Route: the six re-pins belong to the C03 test session
(STATE.json `test_session.C03`); dev is read-only on test files.

## 11. cf-105-vllm-followup C01 — gpu-ai golden re-capture note (dev session, 2026-11-06)

`golden/gpu-ai.config.yaml` re-captured per the §1 command pattern (extract the
`services/gpu-ai/prod/values.yaml` `llama-swap:` subtree → `helm template
llama-swap charts/llama-swap -f <subtree> --set domain=spencerslab.com --set
clusterName=gpu-ai --set bitwardenIds.hf-token=test-uuid --show-only
templates/configmap-llama-swap.yaml` → `.data["config.yaml"]` verbatim; helm
v3.16.4, app-template 5.0.1). Reason = cf-105-vllm-followup C01: the
four-class priority amendment moves the default class 10 → 5 and the peer
floor follows the default class (its D2; cf-105 D6/HR2 superseded), so the
rendered gpu-ai llama-swap config changed by EXACTLY one line —
`priority?: 10` → `priority?: 5` in the `peers.vllm.filters.setParams`
block (T4's re-capture obligation). Captured at branch tip `6a432b751`
(approved plan + up-front test re-pins; the C01 wire edits uncommitted in
the tree at capture time). Sizes: gpu-ai 39159 B → 39158 B (60 models,
2 peers: strata + vllm). The gpu-cluster golden is UNTOUCHED (the block is
gpu-ai-only; T3's hold bar).

Fidelity: the pre-C01 render vs the post-C01 render differ by EXACTLY that
one line (data-string line 1366 — verified before capture), so the `strata`
peer block, the matrix, and every other rendered surface are byte-identical
(§10's one-hunk proof, now a one-line change). The §9.26 column-0
preload-ruling annotation (8 lines, 2026-10-29 + 2026-11-02) is preserved
verbatim at its anchor — T4 exempts exactly that layer; indented `#` lines
are block-scalar macro CONTENT and are byte-pinned as data. Route: shell
write of the re-captured fixture — the edit tool is denied on
`charts/**/tests/**` in dev sessions (the cf-105 C03 precedent's route for
dev-owned test assets); the §1 commands ran verbatim except the
data-extraction step, as in the original capture.

While touching this file: §10's fidelity count is corrected 15-line →
10-line (the cf-105 C03 review measured the `peers.vllm` block's pre/post
render delta as exactly 10 inserted lines, `1362a1363,1372` — the cf-105
deferred item that rides this test touch).

### 9.28 cf-141 tuning wave — the test-session contract (2026-11-10/11)

Plan `2026-11-10-refactor-cf-141-refactor-strata-parallel-tuning` (approved,
Q17 resolved to option (a)). One pre-dev test wave covering C01-C04; the
implementation exists in none of its parts, so the wave ships a designed-red
ledger, each red naming the earliest artifact it waits for. Everything is
offline and deterministic; no network leg was added (digest VALUES stay
live re-reads at the C04 landing round — the new container legs pin ledger
STRUCTURE only).

**Files.** New: `test_strata_tuning_runbook.py` (C01 note validator + era
cross-legs), `test_strata_cf141_envelope.py` (C03), `test_strata_cf141_bump.py`
(C04 chart-side), `evidence/strata-profiles-cf141-pre/` (q4/orca era-0 whole-
file anchor + PROVENANCE). Modified: `strata_testlib.py` (the cf-141 block:
runbook path, era dirs/step tables, ruling table with per-rung owner
citations, env/pin constants, bump literals, pure validators, chain-tip
`profile_fixture`), `test_strata_q4_rung.py` (interlock narrowing + C02 env
arm + probes), `test_strata_config_schema.py` (env law widened to a per-rung
exact table, armed rungs as data), `test_strata_strix.py` (both era chains
accept the cf-141 step kinds), `test_strata_runbook.py` (C02's five doc-truth
arms, render-derived where an era re-moves the number),
`test_strata_c08_rung_shifts.py` (the primary-conv byte-freeze consumption
now reads the era-chain tip — stronger than the old literal), and
`containers/strata/tests/test_dockerfile.py` (C04 bump-era ledger legs).

**Green/red map at write time** (helm v3.16.4 on PATH, `RUN_HF_CHECK` off):
charts 436 passed / 9 skipped / 31 failed — baseline 417/9/0 intact, 19 new
greens (probes, satisfiability, preservation/invariance legs), 31 designed
reds. Containers 25 passed / 3 failed — baseline 24/0 intact, the 4th new
test green (the probe arm). Reds by chunk:
- C01 (13): the nine `test_c01_*` note-arm families, `test_cf141_c02_l2_shipped_in_leg`
  (values env still `{}`), `test_cf141_c03_envelope_shipped_in_legs_per_rung`
  and `test_cf141_c03_boot_read_gates_written` (note is the earliest missing
  artifact; after C01 lands they re-name C03), `test_cf141_c04_runbook_shipped_state_leg`
  (keys on the Dockerfile pair, names C04 directly).
- C02 (6): `test_cf141_q4_profile_env_carries_mmq_kq` + the five doc arms
  (rung-5 24576 survivor, description 90 GiB, service ttl 0, §4/L244
  settlement, dead PIN-ME).
- C03 (5): per-rung parallel table {8,8,8,8,1}, row-H shape trio, the era
  chain (its q4 leg first names C02's un-landed `cf141-l2` step — chain
  order is wave order), the row-H budget derivation (render still conv 32),
  the q4/orca 8-slot overshoot derivations (era-gated `pytest.fail`).
- C04 (7+3): strix 0.1.59 root, drafting ×4 + ornith absence, Q16
  experimental comments, marker pair, ledger fresh-pair proof, Dockerfile
  literals, containers-README Q14 spots (chart side) — mirrored by the three
  container-suite legs.

**Era chain = the ledger (plan law 7).** `CF141_ERA_CHAIN` per rung: q4
`pre → cf141-l2 {env} → cf141-q4parallel8 {parallel} → cf141-bump
{drafting}`; orca `pre → cf141-orca8 → bump`; primary `u14 → cf141-rowh
{args,env,parallel} (shape step; args delta exactly the conv pair) → bump`;
strix `c09 → cf141-strix8 → cf141-bump {exe,lib_dirs,drafting}`; ornith
unmoved (negative pin). C04's shape choice (the chunk delegated "same dir or
adjacent era — test session picks"): ONE merged bump dir — the bump arms
drafting on all four flash rungs and moves strix's packaged root in the same
render state; a separate engine59 dir would require capturing a state that
never exists. Per-file step sets live in `CF141_ERA_STEP_FILE`; the pure
engine-re-pin-era purity law (no primary file in c07/c09 dirs) survives
unchanged. `profile_fixture` resolves the contiguous chain tip, so
consumption moves automatically at each capture and a values move without
its step dir stays red naming the missing step. `PROFILE_FIXTURE_ERA`
gained the q4/orca anchor rows (tail assert keeps the spellings one fact).

**Interlock narrowing (C03 law move 1, executed now).** `parallel` left the
byte-identical sibling loop in `test_c06_profile_shape_and_ud_q4_k_xl_paths`
by owner Q9; the loop iterates `CF141_SIBLING_KEYS`
(= {exe,cwd,lib_dirs,backend,gpu,host} — a second key silently leaving
reddens `test_cf141_interlock_dropped_parallel_leg`, and the loop file names
Q9). Slot counts are per-rung data in `CF141_PARALLEL_RULINGS`, each row
carrying its owner citation. Scale-back of ONE rung is a ruling-table row
re-pin + its era capture — `test_cf141_scaleback_is_a_table_repin_probe`
proves a 4-without-re-pin reddens naming exactly that rung (this is how the
arm gets legitimately re-greened later, law 3: in-round owner word, one rung
per commit, never the loop).

**Runbook validator posture (deviation, recorded).** The chunk text says
"absent = loud skip naming C01"; the launch brief's doctrine (and this
suite's founding rule — strata_testlib header) requires designed RED for a
missing artifact, never a quiet skip. Implemented as red naming C01, which
is strictly stronger than a skip. Satisfiability is proven on the synthetic
compliant note (`test_c01_synthetic_compliant_note_satisfies_every_law`),
so no red in this file can be a broken law; falsified mutants redden by name
(`test_c01_laws_reject_falsified_mutants`): U3-v2 probe inserted, bare
workflow_dispatch, `strata update` as instruction, settled-intent wording,
gate-6 removal, ladder rung dropped, supersession row dropped. The Q12
decline is law-pinned both ways: `/proc`-cgroup probe needles are
unwindowed-absent (a declined probe documented as a scheduled leg is the
"mistaken for answered" class) AND the row-G UNMEASURED/own-probe sentence
must exist (decline recorded ≠ silence).

**Doc arms are render-derived on purpose** (rung-5 conv, values description
cap/conv, service ttl window): C03 re-moves the same sentences to row-H
truth before PR-1 merges, and the arms re-track without weakening (they
pin "the prose equals the render", not one era's number). The static
DOC_TOKENS house-style rows do move at the C03 landing round:
`32768 MiB\s+x 16-slot` → `16384 MiB\s+x 16-slot` (note) and `32\s*GiB
.\s+16\s*slots` → `16 GiB . 16 slots` (README) — the §9.27-precedent
doc-with-law move, never a deletion. DOC_PAIRS, the alternation-count law,
and the strix halo tether are untouched by this wave (C03/C04 preserve them
by name).

**Landing-round inventory (test-session property, by chunk gate):**
- C02 capture round: write `evidence/strata-profiles-cf141-l2/` (verify the
  delta vs pre == exactly `{env}` BEFORE capture, double-capture, PROVENANCE
  with sha/date/commit/determinism lines). No constant edits.
- C03 capture round: write the four envelope step dirs + PROVENANCE; flip
  the two DOC_TOKENS conv rows above; the note's state-board shipped row,
  envelope shipped-anyway rows and boot-read/ladder shipped rows move with
  the same commit-set (the validator arms then clear together).
- C04 landing round: re-pin `test_dockerfile.py` constants by name
  (STRATA_VERSION 0.2.13, FLAVOR_PINS pair with LIVE re-read digests,
  ENGINE_VERSION 0.1.59, STALE_STRATA_TAGS += 0.2.9, STALE_ENGINE_VERSION →
  0.1.55) — the pre-bump arms and this wave's bump-era legs merge back into
  one generation (my structure legs stay as the digest-provenance guard);
  `test_strata_c09_ornith_carry.py` marker regex + `TAG_DIGEST_029` → the
  bumped pair; `test_strata_thin_init.py` strix current label → 0.1.59 and
  the retired set += 0.1.55; write `strata-profiles-cf141-bump/` with the
  four flash files + PROVENANCE; move the note's shipped-state board row to
  0.2.13/0.1.59 (its absence keeps `test_cf141_c04_runbook_shipped_state_leg`
  red by design until then).
- Any per-rung scale-back PR (deferred): edit the ONE ruling-table row +
  citation, capture the new step dir, keep the sibling loop and
  membership guard intact.

**Preserved untouched by this wave** (all still green): q4 `cmd`
byte-equality vs primary (env is not in the identity set — verified),
untouched-profiles arms, strata-config/Deployment/goldens byte arms,
DOC_PAIRS, alternation-count, four-surface label law at 0.2.9 (until C04
moves it), goldens + outer config byte-identical, the c09 migration-order
and version-free enumeration laws.

### 9.29 cf-141 C03 landing round — envelope captures + the two credited doc moves + one missed table (2026-11-11)

C03's validation round (test session; dev's C03 tree uncommitted at HEAD
`8789f33d4`). Postures moved:

- **Four era steps captured** after programmatic §9.16 delta verification
  BEFORE writing (fresh double-render, byte-clean):
  `evidence/strata-profiles-cf141-rowh/` (primary shape step — delta exactly
  `{args, env, parallel}`, args membership held with exactly the
  `--conversation-cache-mib` 32768→16384 pair, slots 16 held, env `{}` →
  `{"STRATA_PLE_AUTO_RAM":"0"}`), `-cf141-strix8/` / `-cf141-orca8/` /
  `-cf141-q4parallel8/` (each delta exactly `{parallel}` vs their chain tips;
  q4's TWO-STEP chain `{env}`→`{parallel}` now machine-verified end to end —
  the proof these are separate Q1/Q9 rulings, not one smuggled change).
  Captures store canonical `json.dumps` bytes (the cf141-l2 convention); each
  dir carries ONLY the file its step moved (`CF141_ERA_FILES`), sha re-read
  off stored bytes in its PROVENANCE. Chain-tip consumption is automatic —
  `profile_fixture`'s era resolution cleared seven capture-gated arms with no
  constant edits (q4/orca/primary/strix preservation arms, the config-schema
  env table, the t0 tail, the c08 conv consumer, the two tuning-runbook era
  gates).
- **The two credited DOC_TOKENS flips** (`test_strata_runbook.py`): the
  house-style cache rows move WITH the docs dev re-moved to row-H truth —
  note `32768 MiB x 16-slot` → `16384 MiB x 16-slot conversation cache`,
  README `32 GiB × 16 slots` → `16 GiB × 16 slots`. The q4-row values,
  DOC_PAIRS, and the alternation-count law are untouched (caps/cgroup did not
  move); the comment block states the flip's era provenance.
- **One missed by-name move, repaired here** (§9.28's C03 inventory omitted
  it): `strata_testlib.PRIMARY_REQUIRED_PAIRS`' static
  `("--conversation-cache-mib","32768")` fed `test_c01_ac5_required_arg_pairs`
  and went falsified by row-H in a way no capture clears — the
  validation-at-fault class. Re-expressed per the era-chain doctrine:
  `primary_required_pairs()` resolves era-scoped flags
  (`PRIMARY_ERA_RESOLVED_FLAGS`) from the primary's chain-tip capture, so the
  arm keeps its law intent (required-pair PRESENCE at the SHIPPED number)
  without a table copy that must be re-remembered every ruling. The stored
  32768 stays as the readable 2026-10-29-ruling history. New probe
  `test_cf141_required_pair_resolution_probe` proves teeth both directions
  era-agnostically: the tip's own value clears, any other value (32768 today)
  reddens by name.
- **Post-round map:** charts 459 passed / 9 skipped / 9 failed — every
  remaining red names C04: the seven `test_cf141_c04_*` version legs,
  `test_cf141_c04_runbook_shipped_state_leg`, and
  `test_cf141_era_steps_are_one_delta_each`, whose body now prints ONLY the
  un-landed `strata-profiles-cf141-bump` step for all four rungs (§9.28's
  credited C04-era leg). Containers 25/3 unchanged (C04 ledger legs).
  helm lint/template clean; aislop ci 0/0/0.
- **C04 landing-round restatement** (unchanged inventory + one): flip the
  pre-bump constants (test_dockerfile STRATA_VERSION/FLAVOR_PINS/ENGINE_
  VERSION/STALE_*, c09_carry marker regex + TAG_DIGEST dict +
  `strata_testlib.CHECKOUT_MARKER`, thin_init current/retired labels), write
  `strata-profiles-cf141-bump/` (four flash files; strix's per-file step
  `{exe, lib_dirs, drafting}` via `CF141_ERA_STEP_FILE`, others `{drafting}`),
  move the tuning note's shipped-state board row — and note that
  `primary_required_pairs()` now auto-tracks the bump era (drafting is not an
  args flag; no conv move pending).

### 9.30 cf-141 C04 test-move round — re-cut carry laws + the by-name constant flips (2026-11-11)

C04 dev r1 returned NEEDS_INFO (carry tripwire fired at v0.2.13), research R3
settled verdict (a) with a re-cut inventory, and this round makes the
CONTRACTS the dev re-launch satisfies. No implementation file touched; the
era chain (author: this session) grew its re-pin doctrine into the
container-side constants.

**Carry patch re-cut laws (`test_strata_c09_ornith_carry.py`).** Byte
fixtures from the live d2f09647 tree (read 2026-11-11, cross-checked against
RESEARCH [86][87][92]): `HUNK1_PREIMAGE_TERNARY` / `HUNK1_POSTIMAGE_TERNARY`
(the kNativeHBytes geometry ternary; re-cut = floor 1024→2048 in BOTH spots,
one line of substance, the `kNativeHBytes =` declaration survives as context,
an added comment ties the floor to `native_act_bytes_for` + #3574 per R3-2),
`HUNK2_PREIMAGE/POSTIMAGE_D_Q6K|_PLAIN` + `GU_FMTS_Q6K_LINE` (hunk 2
UNCHANGED — preimages byte-identical at offset 853, one X(12) addition per
branch, the GU-instantiates-12 census kept checkable). The exactly-2-hunks
law, the #3574-per-hunk provenance law and the re-watch trigger are KEPT
untouched. New header law `test_c09_patch_header_is_re_anchored_to_v0213`:
the generation-tree claim moves to v0.2.13 (R3-5.5), the bare "against the
v0.2.9 tree" sentence may not survive unqualified. The Dockerfile verify-layer
arm re-anchors with the constant (R3-5.2): the 2048 grep must prove the
ternary floor and the retired `kNativeHBytes = 2048` single-line grep must be
GONE (it greps a line that no longer exists — a silent pass on a 1024 tree).
`git apply --check` at v0.2.13 stays the dev-run acceptance; these arms are
its law, written first, currently DESIGNED RED against the v0.2.9 patch.

**§9.28 by-name constant flips (executed — they were this round's, not dev's).**
`containers/strata/tests/test_dockerfile.py`: STRATA_VERSION→0.2.13,
ENGINE_VERSION→0.1.59, STALE_STRATA_TAGS+=0.2.9, STALE_ENGINE_VERSION→0.1.55;
`FLAVOR_PINS`' digest slot became a LIVE-RE-READ OBLIGATION (dev r1's open
question answered: the pairing arms pin freshness STRUCTURE — 64-hex paired
digest, not-a-retired-value, dated re-read record, com.strata.engine 0.1.59
proof — via the new shared `_readme_tag_digests` parser; the FROM-line arm now
cross-checks README vs Dockerfile directly instead of a remembered constant).
`RETIRED_FLAVOR_PINS` keeps the 0.2.9 pair exactly for the copied-not-re-read
guard. `test_c07_readme_ledger_homes_the_moved_pins` absorbed the Q14 folds
(alpine 3.24, 110Gi). The two generations merged as §9.29 promised: the
cf141_* flavor/four-surface/ledger arms were retired into the flipped generic
arms (one generation each); the probes arm stays and exercises the same
parsers. `strata_testlib.CHECKOUT_MARKER` + new `CHECKOUT_MARKER_ID` flipped
to the 0.2.13 pair (tail assert ties the spellings — the §9.29 value-bearing-
TABLES lesson applied preemptively). `test_strata_thin_init.py`: strix current
label → the CF141 constant, retired set gains 0.1.55. c09 marker STRUCTURE
arms went version-agnostic (mechanism), the pinned pair moved to the new
`test_c09_checkout_marker_pair_is_one_fact_driver_and_host_prep` (content-
compared pair in the driver AND the host-prep §2 refresh sentence — the R2-B
"note L239" surface; a stale marker in the note is a dead operator trail).
`test_strata_strix.py`: chain docstring restated for the merged bump step
(per-file `CF141_ERA_STEP_FILE`); the halo tether keeps its mid-bump
half-edit teeth untouched — moved values vs frozen fixture vs Dockerfile
label are three chances for a half-landing to redden.

**Post-round map (helm on PATH, gates off).** C03's carried minors landed
with this round: m1 — the six cf141-era PROVENANCE determinism lines now
state what was actually compared (parsed ConfigMap DATA at object level +
canonical re-verification, not "full render byte-compared"); m2 — the
config_schema t0-tail and the envelope overshoot-arm messages dropped their
stale pre-C03 tense (era-chain-tip wording; the scale-back re-pin route named
instead). **Post-round map:** Charts 455 passed / 9 skipped /
11 failed — every red names a not-yet-landed C04 dev literal (bodies
verified): c09 hunk1/header/verify-layer/README-ledger/marker-pair (5), bump
strix-root/drafting/Q16-comments (3), era-steps (walk prints ONLY the
un-landed cf141-bump step ×4), thin_init strix-label, tuning-runbook
shipped-state leg; 4 previously-green arms flipped by the re-anchor (hunk1,
verify, README-ledger, thin_init-strix) — that is the ledger working, the
dev round's acceptance targets. Containers 18 passed / 7 failed, all 7
naming the pre-bump Dockerfile/README literals. `test_c09_hunk2_adds_X12…`
stays GREEN against the old patch as designed — hunk 2's preimages are
byte-identical at both tags, which is exactly R3's finding.

**C04 landing round now owes (by name):** values drafting×4 + Q16 comments +
strix root; Dockerfile pair/clone/labels + verify-grep re-pin; README ledger
live re-read (digest VALUES + date) + Q14 rows; fetch_models.sh marker pair;
host-prep §2/§3.3/§6/§7 surfaces if touched; the n1 comment fold (values,
coordinated text delivered in the test RESULT); capture
`evidence/strata-profiles-cf141-bump/` with the per-file step sets (§9.28's
shape design-call), PROVENANCE on the m1 wording; then `test_cf141_*`
era/runbook legs clear and the gate-1 same-day re-fetch + P1 probe trio
(RESEARCH R3-3, user leg) stand before ready.

### 9.31 cf-141 C04 landing round — the hunk-1 count repair + the bump-era capture (2026-11-11)

C04's landing round executed against dev r2's UNCOMMITTED tree at HEAD
`1e20b574c` (tests/** only; no commits, no implementation edits).

- **§9.30's validation_at_fault, repaired mechanically:**
  `_hunk1_recut_violations` counted EVERY added/removed line containing
  `native_act_bytes_for` toward the one-line-of-substance law, while its own
  carry-comment clause requires an added line naming that function — no
  valid patch could clear both. Fix: the substance count excludes comment
  payload (`not ln.strip().startswith("//")`); the comment stays
  law-required. Four-way verification ran the actual patch state and three
  mutants: real patch GREEN; carry-comment stripped → comment clause RED;
  a second substantive `+` ternary line → "ONE line" RED; the floor moved in
  only one of the two spots → byte-exact RED. Law intent survives both
  directions; the mutation probes stand.
- **The cf141-bump capture** (the merged era §9.28 shape-devised; §9.30
  owed): re-verified independently BEFORE capture — primary/orca/q4 delta
  vs their C03-era tips == exactly `{drafting}` = `"mtp"`; strix ==
  `{drafting, exe, lib_dirs}` per `CF141_ERA_STEP_FILE` (0.1.59 halo root +
  the pin, one render state); ornith untouched, no file in the dir; env /
  args / parallel / caps frozen everywhere; the q36 closed-world check holds.
  Double render byte-clean (a first back-to-back pair differed at raw-stdout
  level — reproduced not at all afterward; retried with two further
  byte-equal pairs + object-equal CM data on every run, recorded in the
  PROVENANCE rather than smoothed over — the m1-accurate wording). Four
  canonical files + PROVENANCE (shas re-read off stored bytes, HEAD
  `1e20b574c` + uncommitted-C04-tree note, closes the cf-141 chain: q4 era
  3 / orca era 2 / primary+strix era 5 final).
- **Final map:** charts 466 passed / 9 skipped / 0 FAILED — every leg that
  was designed-red now passes by name (c09 re-cut five, bump chart legs,
  era-steps walk, thin_init strix, tuning-runbook shipped-state leg); §9.30's
  arithmetic (460 pre-round + 5 capture-gated + the 1 repaired c09 arm)
  lands on 466, the "465" headline was one short of its own formula.
  Containers 25 passed / 0 failed (the 7 flipped-constant reds cleared by
  dev r2's Dockerfile/README; the probe arm keeps its teeth). helm lint +
  template clean; `aislop ci --changes` 0 errors / 0 warnings / 0 fixable.
- **n1 folded (verified by read, arms green):** the q4 values comment now
  carries the "NO concurrencyLimit" line (values L2409); README ledger shows
  the 0.2.13 fresh-digest pair with the 2026-11-11 dated re-read and the
  com.strata.engine 0.1.59 proof; the halo tether binds the strix fixture to
  the single 0.1.59 root the re-cut Dockerfile names.

The cf-141 era chain is CLOSED. What remains is exactly what the plan always
kept outside the offline claim: C04 review, the gate-1 same-day re-fetch
refresh + P1 probe trio + soak watch (user legs), and the owner's PR-2
landing. A future carry drop (upstream ships q36 first-class), any scale-back
PR, or any further bump adds a step; nobody edits an era in place.
### 9.32 cf-141 C05 test round — official-first apt fallback, red-first (2026-11-11)

Owner CI-delta directive (DECISIONS 2026-11-11) contracted into
`containers/strata/tests/test_dockerfile.py` before the dev round (PR-3
shape; no version/label/marker/ledger literal moves — the C04 landed arms are
this chunk's preservation run and all still pass):

- `test_c05_apt_step_official_first_with_fallback` — DESIGNED RED now (body:
  "no `|| {` fallback guard in the apt RUN"): one ubuntu apt RUN; bare
  `apt-get update` as the official-first attempt; inside the guard ONE sed
  rewrites BOTH stanza hosts (archive + security) to
  `http://mirrors.edge.kernel.org` in the deb822 `ubuntu.sources` and retries;
  install flags (`DEBIAN_FRONTEND=noninteractive`, `--no-install-recommends
  build-essential git ccache`) and lists-cleanup gated behind the pair. The
  default both-host form is the coord ruling; if dev's Task 2.2 probe shows
  kernel.org lacks `noble-security`, the stanza-drop alternative routes back
  through the test session (this clause re-pins by name) — never a silent
  relaxation.
- `test_c05_no_unconditional_mirror_use` — green tripwire: every kernel.org
  mention must sit after the guard of the apt step; nothing in the apk step;
  red if the fallback is ever hoisted onto the primary path.
- `test_c05_run_step_count_and_order_preserved` — the landed 18-step keyword
  sequence pinned as `C05_BASELINE_STEPS`; the rewrite must occupy the one
  apt RUN in place.
- `test_c05_readme_toolchain_row_tracks_the_apt_step` — docs move with the
  law, conditional both ways: baked-at-build tokens stay; once the step
  carries the guard, the README L26 toolchain row must name the fallback +
  mirror/official clause (the dev-brief row text was delivered in the test
  RESULT; docs follow the step in the same chunk).
- `test_c05_shape_probes_redden_the_owning_legs` — the chunk's non-vacuity
  list runs offline through the same validators (hoisted sed reddens both
  legs; added RUN reddens the count leg; guard-without-retry reddens; the
  synthetic landed-good shape clears).
- Scoping (chunk Task 3): `test_c07_build_never_executes_the_fetch_driver`
  now builds its blob over logical steps minus the ubuntu apt RUN — the leg's
  subject is the weight-fetch machinery; the apt mirror text is C05-leg
  territory (scan assertions otherwise unchanged). A shared logical-step
  parser `_dockerfile_steps` joins continuations so order claims speak about
  one RUN, not the file.

Map at authoring (no renders needed — this file is text-law only): containers
29 passed / 1 failed — the single red names C05 with the guard-absence body;
the C04-era 25 baseline legs unchanged and green. Chart suite untouched (no
chart file moved; 466P/9S/0F stands from §9.31); aislop ci --changes clean.
**CORRECTION — dated addendum to §9.32 (2026-11-11, C05 correction round).**
The official-first `|| { sed → kernel.org && retry; }` shape this section
contracted is WITHDRAWN and its three C05 legs re-pin: CI ran the landed
guarded step (main build @ `f58334ffe`) and the fallback never fired —
`apt-get update` exits 0 while every stanza host is unresolvable (failed
fetches surface as `W: … ignored, or old ones used instead`), so the `||`
branch is structurally dead against the failure it was written for and the
step died later at the install's `E: Unable to locate package`. The
dash-behavior proof stubbed the update as failing; real apt does not.
Reinstated per the owner's verbatim directive (DECISIONS "Coord rulings
(2026-11-11)"): the unconditional form — sed re-points BOTH deb822 stanza
hosts at `http://mirrors.edge.kernel.org` FIRST, then the single
`apt-get update`, then the same gated install. §9.32's arm-name ledger is
superseded by §9.33; the §9.32 text stands as the record of what was
authored before the CI evidence, per append-only doctrine.


### 9.33 cf-141 C05 correction round — unconditional re-point reinstated, red-first (2026-11-11)

The re-pin lands in `containers/strata/tests/test_dockerfile.py` (tests/**
only; zero implementation edits; the guarded shape is what is landed and the
new laws are red against it, per the immutable-contract rule):

- `test_c05_apt_step_official_first_with_fallback` → **replaced by**
  `test_c05_apt_step_unconditional_repoint_before_single_update`: ONE ubuntu
  apt RUN; a sed re-pointing both stanza hosts to the kernel.org mirror in
  the deb822 `ubuntu.sources` BEFORE the update; exactly ONE `apt-get
  update` (a retry pair is the withdrawn corpse); no `||` text; install
  flags/set (`DEBIAN_FRONTEND=noninteractive`, `--no-install-recommends
  build-essential git ccache`) and lists-cleanup gated behind, unchanged.
- `test_c05_no_unconditional_mirror_use` → **inverted** to
  `test_c05_no_guard_structure_or_pre_sed_update`: the re-point being
  unconditional is now the required posture (shape arm); forbidden are
  `||` remnants, an update reachable before the sed, mirror text on any
  non-apt step, and ubuntu-mirror/guard contamination of the alpine apk
  step (out of scope, different mirror family).
- `test_c05_run_step_count_and_order_preserved`: unchanged law;
  `C05_BASELINE_STEPS` verified NOT to move (the sed joins the same RUN;
  18 keywords hold for guarded interim AND target — proven green on the
  landed tree and on the scratch target).
- `test_c05_readme_toolchain_row_tracks_the_apt_step` → conditions follow
  the new form, covering the doc pair as one law: the apt step's
  why-comment block AND the README L26 toolchain row must name the
  kernel.org mirror and the unconditional posture, keep the baked-at-build
  tokens (`baked`, `apt`, `no pod-start apt`), and hold NONE of
  `C05_WITHDRAWN_CLAIMS` (official-first / never the primary / self-retir /
  only-on-failure family / fallback) — dead prose is as withdrawn as the
  dead guard.
- `test_c05_target_form_clears_every_law_and_guarded_mutants_redden`: the
  §9.32 probes arm re-pointed — the landed GUARDED run reddens shape +
  guard legs; hoisted update-before-sed reddens both; withdrawn comment and
  old row redden the doc law; apk contamination and stray mirror text
  redden the guard law; a step added reddens the count law; the synthetic
  TARGET clears all of it.

Red-first map at authoring: containers 27 passed / 3 failed — the three C05
shape legs, bodies quoting the withdrawn-guard evidence and the landed
README claims verbatim; 25 baseline/C04-preservation legs unchanged green.
GREEN-on-scratch: the full patched container tree (target RUN + comment +
README row, `sh -n`/`dash -n` clean on the logical script) clears every
C05 leg; the single scratch failure is a `/tmp/opencode/charts` stale-copy
artifact of `test_c07_engine_package_labels…`'s REPO_ROOT path (passes on
the real tree — re-run proved it). Exact target texts validated here ship in
the test RESULT for dev byte-compatibility; the README L26 row and the
comment block move with the step in the same chunk (docs law). The C04
ledger/era/carry laws and every chart-side arm are untouched — charts suite
NOT re-run with reason: no chart file moved this round (466P/9S/0F stands).
**r3 addendum to §9.33 (2026-11-11, dated — not a rewrite).** The
unconditional sed landed and worked (CI fetched kernel.org URLs) but the
runner could not CONNECT on :80 — timeout after successful resolution — and
the https leg of the same suites answered 200 in the serveability probes, so
the coord ruling (DECISIONS, "C05 r3") moves the replacement endpoint and
the law followed, one token per surface: old → new expectations
`test_c05_apt_step_unconditional_repoint_before_single_update` replacement
URL `http://mirrors.edge.kernel.org` → `https://mirrors.edge.kernel.org`
with the http form now its OWN violation class ("re-pointed to PLAINTEXT…" —
a plaintext fetch after the ruling is the regression, distinct from a
missing re-point); `test_c05_readme_toolchain_row_tracks_the_apt_step`
mirror literal follows (https required, the bare-http endpoint claim
forbidden as a row still advertising a filtered path as live; the
withdrawn-posture and baked-at-build tokens unchanged); the step's
why-comment law stays scheme-agnostic (it pins the mechanism's why, and
naming "the https kernel.org mirror" is the validated target wording, not
an enforced token); fixtures `_C05_TARGET_RUN`/`_C05_GUARDED_RUN` + the
synthetic target row re-armed at https, and a NEW probes mutant: the
plaintext-replacement run must produce exactly two PLAINTEXT violations.
Source-side stanza patterns keep matching the base's http URIs (the sed's
left side is what Canonical ships; only the RIGHT side is https). Rackspace
standby is a ruling contingency, not a law; the CA-store pre-verify
(`/etc/ssl/certs/ca-certificates.crt` in the gfx120x rootfs, layer-0 read)
is the dev round's evidence obligation before re-landing, and :443
reachability from the runner is what the next CI run proves — no test
precedes either. Step-shape, order/count (`C05_BASELINE_STEPS` unmoved) and
every preservation arm unchanged. Map at r3 authoring: real tree 28 passed /
2 failed — precisely shape + docs, bodies quoting the two PLAINTEXT host
regressions and the row's http literal; /tmp scratch carrying the https form
(comment + sed + row) 30 passed / 0 failed (REPO_ROOT-relative arms wired via
charts/ + renovate.json symlinks — the §9.33 stale-copy artifact class is now
pre-empted, not rediscovered); sh -n + dash -n clean on the joined https
step. Deliverables: the exact target RUN and README row validated green on
scratch ship in the test RESULT for dev byte-compatibility.

## 12. cf-143 feat-radiance-replaces-strata — the whole-wave test contract (test session, 2026-11-11)

Plan `2026/2026-11-cf-143-feat-radiance-replaces-strata` (approved, owner rounds
1-2 + approval + R6 fold-in; chunks C01..C07, waves 1-4). One pre-dev test wave:
the implementation exists in none of its parts, so the wave ships a designed-red
ledger, each red naming the earliest chunk that turns it green. No network legs.
Naming law everywhere: "radiance" = the `stilldeadcode/radiance` ENGINE;
`charts/vllm` is the magiccodingman/vllm-radiance FORK lane; Strata is unrelated
and LIVES (Q5) — the re-pinned names say which.

**Baseline (pre-wave, helm on PATH after `helm dependency update` on both charts):**
`charts/llama-swap/tests` 466 passed / 9 skipped (the standing RUN_HF_CHECK /
RUN_FLAG_AUDIT evidence gates) / 0 failed; `charts/vllm/tests` 36 passed;
`bash tests/pipeline-models/surface.sh` M1..M7 all green;
`bash tests/notes/vllm-runbook.sh` and `bash tests/services/vllm-dashboards.sh`
PASS. Fresh-worktree 17-red on charts/vllm/tests WITHOUT the dependency fetch is
the known mass-skip-adjacent shape — always export PATH + `helm dependency update`
first (repo law).

**Files written (chart `tests/` + top-level `tests/` only — zero implementation
edits):**

| file | chunk | kind |
|---|---|---|
| `charts/llama-swap/tests/evidence/radiance-peers-expected.yaml` | C04 | the sibling peer evidence (D13 per-key single source; dev conforms values to it) |
| `charts/llama-swap/tests/evidence/cf143-pre-ticket-strata/gpu-ai.strata-docs.yaml` | C04 | pre-ticket strata render baseline (Q5 byte-identity; captured via `S.render_service_overlay` at clean tip `ee102d959`, 4 docs, parse-compare) |
| `charts/llama-swap/tests/test_vllm_peer.py` | C01 | RE-PIN: the enable-era contract inverts to the DISABLE witness (peers.vllm ABSENT, peers.strata live-wave-pinned, golden vllm-free + byte-stable) |
| `charts/llama-swap/tests/test_vllm_disable_contract.py` | C01 | new: AC1 three shapes (parse), AC2 workflow extraction BOTH directions (executes the workflow's own line), AC5 catalog loader, AC7 cf-143 markers per site, naming-landmine comment bar, runbook retirement pair |
| `charts/llama-swap/tests/test_radiance_peer.py` | C04 | new: peers.radiance exact-from-evidence, peers.strata present-and-unchanged, golden two-peer shape, gpu-cluster HOLDs |
| `charts/llama-swap/tests/test_coexistence_wiring.py` | C04 | new: strata render byte-equal to the pre-ticket baseline, seven-flag enable-set parse pin, charts.radiance internal shape + appset name evidence, service block scalars-only + dual-edit, ingress two-skip-comments, custom-values radiance-free, radiance-out-of-matrix |
| `charts/llama-swap/tests/test_cf143_naming_flip.py` | C07 | new: the "render-suite re-pin" — the gpu-ai render pins the main container's limit to `amd.com/gpu-8060s: 1`, requests mirror-clean, values text has no live bare claim, the fallback comment retired to realized prose (golden ConfigMap unaffected — pod resources are not in it) |
| `charts/llama-swap/tests/llama_swap_testlib.py` | C01/C04 | `PEER_VLLM` retired (era constant, consumers re-pinned; history here + git); added `RADIANCE_PEERS_EVIDENCE` loader + `expected_radiance_peer` (the wave-law validator) |
| `charts/llama-swap/tests/test_config_parity.py` `_assert_strata_peers` | C01+C04 | RE-PIN: peer-key WAVE law {strata}/{strata, radiance}, radiance leg read live from the sibling evidence (strata legs byte-untouched) |
| `charts/llama-swap/tests/test_flashnext_blast_radius.py` `_cf77_peers_carved` | C01+C04 | RE-PIN: the vllm-golden carve leg becomes the radiance-evidence carve leg; the strata legs read live (D13's "re-align automatically" property) |
| `charts/llama-swap/tests/test_strata_wiring.py` | C01+C04 | RE-PIN: single-peer equality leg → the same wave law (test-listed: "anything that hardcodes peers-map equality gets the radiance carve-out") |
| `charts/radiance/tests/{radiance_testlib,test_render,test_serve_args,test_contract,test_peers_stability,test_resource_name_identity,test_renovate_ledger}.py` | C02 | the FULL-profile chart contract: AC1/AC2 shape (privilege/hostPath ABSENCE load-bearing per Q7, Guaranteed pairs BOTH containers per D15, named-pool claim), AC3 set-equality + absence needles + scalar splices + dual-edit guard (C04-gated), AC4 cross-chart name identity vs C07's ledger, AC5/AC6 metadata+workflow, the single served-id authority |
| `charts/amd-gpu/tests/{amd_gpu_testlib,test_render,test_provenance}.py` | C07 | vendored-chart render contract (args trio + product flag, `-v=5` asserted SEPARATELY, name-pinned objects / no orphan-rename, labeller+nfd render nothing) + the D19 governance machine-check (fork point 0.22.0/`amd-gpu-helm-0.22.0`/`791ada88…`, delta, refresh trigger, docker pin, 64-hex digest ledger, expected-names ledger block) |
| `tests/services/amd-gpu-naming.sh` | C07 | n1 entry-internal shape + helm-pin-migrated + appset name evidence; n2 flip needle + OWNER-EXECUTED same-wave commit guard (review sets `AMD_GPU_FLIP_COMMIT=<sha>`); n3 whole-repo bare-claim sweep; n4 the ledger block C02 reads; n5 the render-CI clone |
| `tests/pipeline-models/surface.sh` | C01+C05 | M3 HOLD→ABSENCE, M4 retirement negative needles, M7 vllm legs retired (background row + 10+ bar stay; the disable re-pinned parse-level); NEW M8 radiance arm — see posture below |
| `tests/notes/radiance-runbook.sh` | C06 | T1-T5 designed-red against the step names the chunk sets (twelve groups 0-11, OWNER-EXECUTED command law, shipped-args == chart serveArgs single-block equality, digests pairing runbook↔charts↔renovate, higher-wins 9/5/1 BOTH runbook and catalog, five (a)-(e) gates + sysfs receipts + fallback-trap tree, T4 citations into §R6, the full T5 marker set) |
| `tests/notes/radiance-tp2.sh` | C03 | T1-T3 designed-red (≥12 sections + cf-143 provenance + feeds-card line; the T4-shape citation resolver pointed at this folder's RESEARCH.md; the chunk's needle set incl. the two absence bars) |

**surface.sh run posture (M8).** C01's AC6 requires the BARE run to PASS with the
vllm legs retired and radiance legs not existing yet, so M8 joins the suite as an
explicit-run arm: default set stays M1..M7; C05 and the final review run
`M1..M7` bare PLUS `bash tests/pipeline-models/surface.sh M8` (the cf-105
"M7-before-C04" posture, relocated so no bare intermediate run breaks). M8's
M6-mirror extension is the DUALITY law: M6's pairsync + `generate --check` +
second-generate-noop covers drift repo-wide, and every M8 table leg runs against
`$PM_SRC` AND `$PM_GEN` — a half-regenerate cannot pass the arm pair (the chunk's
"regenerate into a temp HOME" reading; deviation recorded: reusing M6's in-repo
regeneration instead of a second temp-HOME machinery, the property is identical).

**Golden/capture obligations (paired, dev-side).**
- C01 re-captures `golden/gpu-ai.config.yaml` with the values comment-out (§1
  pattern; the re-pinned `test_vllm_peer.py` T4 + parity era legs are red until
  it lands, green at once after — the capture itself is the dev obligation,
  cf-105 C03 precedent). This wave PRE-CAPTURED nothing: the golden still shows
  the live vllm era, which is exactly what T4/parity name red.
- C04 re-captures again for the two-peer shape (test_radiance_peer T3).
- C07's one-line chart-values flip ALSO changes the default-OFF render, so
  `evidence/off-parity/render-default.yaml` re-baselining is due in the C07
  landing round per the §9.8-era cadence (test-session action, byte arm only,
  never while the structural arm is red). It is NOT pre-applied here — the
  baseline must keep matching the approved CURRENT state between chunks (the
  cf-105-vllm C01-era chain). n3's sweep deliberately EXCLUDES
  `charts/*/tests/**` fixtures (renders, guarded by that cadence, not by the
  live-claim needle) — recorded reading, chunks/C07.md AC4's "comments exempt
  per the suite's own pattern" extended to fixtures for the same reason.
- Radiance's own golden: none named by C02 (render-verbatim tests instead).

**Evidence law (D13) as executed:** `strata-peers-expected.yaml` is byte-untouched
by this wave (its per-key scope keeps governing strata + the cf-77 additive
delta); the radiance sibling is its first per-key extension. `test_strata_untouched.py`
needed no re-pin (it carries no peers-map-equality leg — audited).

**Red ledger at handoff (this session's additions; all name their chunk).**
C01 LANDED (dev round + the 12.1 test repair round, 2026-11-12): its row is
the history of what was greened; every surviving red names C02/C03/C04/C05/
C06/C07 — at the tree after the C07 landing round (12.2) `charts/llama-swap/tests`
= 5 failed (all C04 wiring/golden-era arms; the 3× C07 naming-flip reds went
green, off-parity re-baseline dissolved) / 488 passed / 9 skipped (standing
evidence gates), `charts/vllm/tests` = 36 passed (incl. the 12.1 era
re-pins), `charts/amd-gpu/tests` 15/15 + `amd-gpu-naming.sh` PASS,
`radiance-tp2.sh` PASS (C03 landed), surface.sh bare = PASS; M8 and the
radiance suite went green with the C02/C05 rounds (12.3/12.4) — the only
designed-red left is `tests/notes/radiance-runbook.sh` naming C06
*(and it flipped with 12.5 — every row below is history by this line)*:

| red arms | chunk that greens them |
|---|---|
| ~~test_vllm_peer T1+T4; test_vllm_disable_contract 8 of 9 legs; parity gpu-ai era leg; blast-radius carve refusal leg; strata_wiring peers-map leg; surface.sh M3/M4/M7~~ — **GREEN since the C01 landing round (see 12.1)** | **C01 (landed)** |
| ~~charts/radiance/tests: 37 arms~~ — **GREEN since the C02 landing round (12.3) — suite 41P/0S/0F after the cross-chart era re-pin; the two c04_wiring skips bound when C04 landed (12.4)** | **C02 (landed)** |
| ~~charts/llama-swap/tests/test_cf143_naming_flip 3 arms + charts/amd-gpu/tests 15 arms + amd-gpu-naming n1-n5 + off-parity re-baseline duty~~ — **GREEN since the C07 landing round (see 12.2; the re-baseline dissolved under B1)** | **C07 (landed)** |
| ~~test_radiance_peer 2 arms, test_coexistence_wiring 3 arms (entry/scalars/skip-comment) + the 5 HOLD/green legs that must STAY green~~ — **GREEN since C04 landed (capture provenance in 12.4)** | **C04 (landed)** |
| ~~tests/notes/radiance-tp2.sh T1-T3~~ — **GREEN (C03 landed, suite PASS)** / ~~surface.sh M8~~ — **GREEN since the C05 landing round (12.4)** | ~~**C03 (landed)**~~ / ~~**C05**~~ (landed) |
| ~~tests/notes/radiance-runbook.sh T1-T5~~ — **GREEN since the C06 landing round (12.5) — 5 ok/PASS on the shipped doc, two latent flag-position sites repaired** | **C06 (landed)** |

HOLD-green (must stay green across every wave): the coexistence baseline +
enable-set + appset-name + custom-values + matrix legs, gpu/gpu.config golden
hygiene, M1/M2/M5/M6, M7's boards/kickoff/background legs,
charts/vllm/tests' 36 (the chart is byte-untouched by design — AC3),
vllm-dashboards.sh (owner's follow-up, untouched).

**Deviations/interpretations (plan- and DECISIONS-supported):**
1. Sentinel-parity leg scoped to vllm/radiance lines: the FULL gpu-ai render
   legitimately carries the hf-token `OVERRIDE_VIA_CUSTOM_VALUES` sentinel
   (gotcha 5; the existing suite's sentinel arms are line-scoped for exactly
   this reason). C01's bullet read against that law.
2. M8 out of the default set (run posture above) — keeps C01 AC6's bare-PASS
   honest while C05's legs exist from this wave up.
3. `vllm: {}` pinned as the EXPLICIT empty flow map (parses to `{}`, not None):
   the chunk's shape word `{}` + the extraction leg must dump `{}` for the helm
   -f step, so the null variant is rejected.
4. C05 "live-row set == {strata five-ish as today, radiance trio added, vllm
   trio commented}" executed as the DELTA contract vs the frozen 86-key cf-143
   base (added == radiance trio, removed == vllm trio) — the executable exact
   reading of "as today" without freezing unrelated future growth into this
   ticket.
5. C03/C06 citation resolvers accept `RQ<n>` / `R6-Q<n>` / `R6-Q<n>-<row>`
   (validated against the §R6-Q4 table rows) / `§R6` / `OQ<m>` (the main
   Open-questions list) / `R6 OQ<m>` (the R6 residual list); bracketed `[S<n>]`
   source ids stay T4-inert by the standing vllm design.
6. The runbook's shipped-args equality contract: EXACTLY ONE fenced block
   carrying `--served-model-name qwen3.8-flash-next-radiance` in the doc,
   flag-set equality against the chart values. The chunk's "rendered args ==
   chart needle set (read-only)" operationalized.
7. OWNER-EXECUTED marker: the runbook's command-law exemption token for the
   documented `kubectl scale` lines (same line or the previous one) — the
   chunk's "the checker distinguishes 'owner runs' prose from repo commands"
   shape; `kubectl exec` stays barred even owner-side (no pod-exec tier,
   AGENTS MCP law), `argocd app sync` barred outright (vllm T2 law carried).
8. docker build legs: N/A this ticket (no containers/ change) — recorded
   honestly per the repo's CI-deferred posture.

### 12.1 C01 landing round — the disable lands, the golden re-captures, the runbook retires, 4 charts/vllm arms era-flip (dev + test repair, 2026-11-12)

Coordinated round on the uncommitted C01 dev tree (branch tip `6400c3331` +
dev edits). Dev landed: the services `charts.vllm` entry + `peers.vllm`
commented with the cf-143 marker, the top-level `vllm:` key kept as an
EXPLICIT EMPTY FLOW MAP in split-line form (`vllm:` / marker comments / `{}`
— parses to exactly `{}`, my AC1 leg + the trio leg both read it), the two
overrides preserved commented underneath; the workflow extraction hardened to
`d.get('vllm') or {}`; the three jsonc vllm rows commented (strict JSON
parses, 83 live rows, zero live vllm keys); the runbook doc DORMANT header
(cf-143 + superseded, body untouched); `tests/notes/vllm-runbook.sh`
DELETED. The chart implementation `charts/vllm/{Chart.yaml,Chart.lock,
values.yaml,templates/**}` is byte-untouched — AC3's reversible-while-
disabled witness.

**Golden re-capture provenance (dev obligation, §1 pattern; this wave's
TEST_SPEC note is mine per §12):** `golden/gpu-ai.config.yaml` re-captured at
39158 → 38944 B (handoff byte counts; the file's only data change is EXACTLY
the 10-line `peers.vllm` block deletion, verified pre-capture by the dev's
render diff — llama-swap full render pre/post differs by the same 10 lines).
The §9.26 column-0 preload-ruling annotations are preserved verbatim at their
anchor (T4's exempted layer); the gpu-cluster golden untouched. The
re-pinned `test_vllm_peer.py` T4 + the parity era legs went green at once
with the capture — no residual drift reds.

**vllm-runbook.sh retirement record (the §12 "retirement note" owed here):**
`tests/notes/vllm-runbook.sh` (the cf-105 C06 / cf-131 C05 contract suite for
`.agents/notes/vllm-on-target-acceptance.md`) is retired WITH C01 — the vllm
(vllm-radiance FORK lane) catalog rows it cross-checked are disabled, so the
suite retires with its lane (owner Q3, DECISIONS D6: "the vllm-runbook suite
retires when its catalog rows sleep"). Its memory lives in TWO places by
design: the negative needle in surface.sh M4 (suite ABSENT + the doc's
cf-143/superseded header check — M4 goes red if anyone resurrects the script
or the doc loses its header) and `test_vllm_disable_contract.py::test_runbook_doc_kept_superseded_and_script_retired`.
The runbook DOC itself STAYS (header-only edit) — engine dormant, owner
circles back; deleting the body would have broken the reversible-while-
disabled law.

**4-arm era inversion (validation-at-fault, coord-routed to the test session
per pipeline-gates; referee = chunks/C01.md AC1 + AC3).** The C01 dev hit 4
charts/vllm/tests arms pinning ENABLE-era service shapes — a collision the
plan foresaw (EXPLORE test-breakage inventory) but the wave's HOLD list did
not cover, because charts/vllm/tests was expected byte-untouched while its
ARMS couple to the service block. Mechanically re-pinned, semantics kept:

1. `test_trio::test_trio_charts_vllm_entry_is_exact` — enable-era exact-entry
   equality → the AC1 DISABLED shape: no live `vllm` key under charts, the
   exact `{namespace, ServerSideApply: "false"}` trio preserved commented
   (the re-enable recipe, gotcha-6 pin included), cf-143 marker within the
   900 chars above the commented block (AC7).
2. `test_trio::test_trio_vllm_block_carries_the_two_overrides` — enable-era
   exactly-two-overrides equality → top-level `vllm` parses to EXACTLY `{}`
   (the gotcha-14 workflow survivor, null rejected) with both overrides
   (`modelPath`, `rocrVisibleDevices: "0"`) present commented underneath the
   key + the cf-143 marker in that region.
3. `test_render::test_ac2_serve_args_are_the_contract_recipe_verbatim` and
4. `test_render::test_ac2_container_env_is_exactly_the_contract_set` — SPLICE
   SOURCE re-point only: both still render at SERVICE level (the {}-overlay
   must stay INERT — the dev's cmp proof: service-level render byte-identical
   to the chart-default render), and read the model/rocr splice values from
   the CHART's own `app-template:` values keys (gotcha 7 already made the
   chart the true splice source; the enable-era service mirror retired with
   Q3). The full contract bars are unchanged: recipe verbatim + args[0]
   model-path law + no-double-verb + the 21-var exact env set + the named
   drops + the hard-read idiom (no default that could hollow the assert).
   Each arm gained the `block == {}` era guard, so a re-enable that
   reintroduces service-side overrides goes RED here and forces a test-
   session re-pin — the same era-inversion shape `test_vllm_peer.py` applies
   from the peer side. No other arm in either file moved; the
   skip-comment/no-subdomain/sibling-surface HOLDs and AC1's dual-render
   sentinel bar are byte-untouched and green.

**Bar after this round** (all PATH-exported, deps fetched): `charts/vllm/tests`
36 passed / 0 failed · `charts/llama-swap/tests` 8 failed / 485 passed /
9 skipped (residuals name ONLY C04 ×5 — radiance peer + wiring legs — and
C07 ×3 — the flip needles) · `bash tests/pipeline-models/surface.sh` bare
PASS (9 ok, M1–M7 — M3 absence/M4 retirement/M7 parse-absent flipped green
by the dev landing) · `surface.sh M8` designed-red naming C05 ·
`tests/services/vllm-dashboards.sh` PASS (untouched) · `charts/radiance`
37F/2P/2S + `charts/amd-gpu` 15F + the notes suites red naming their chunks
(unchanged posture). Review's C01 bar: the 13 flipped arms + bare surface —
green.

### 12.2 C07 landing round — the off-parity re-baseline DISSOLVES (B1 shield), naming-flip and n2/n3 re-scoped to per-cluster truth (test session, 2026-11-12)

**The §12/§12.1 scheduled re-baseline — one entry:** the C07 landing round
planned a re-capture of `evidence/off-parity/render-default.yaml` (round-1's
tree-global flip would have moved exactly the main-container claim line — the
§9.8-era cadence assigned it to this session in C07's landing round). Owner
B1 (DECISIONS D21) moved the flip to the gpu-ai SERVICE OVERLAY, so the
default render NEVER moves: the fixture is byte-equal on the landing tree
(`test_c01_off_render_byte_identical_to_baseline` PASS, `git status` shows the
fixture untouched), the structural arm likewise untouched, and NO sanctioned-
growth allowance was engaged anywhere. The re-baseline collapses to this note
— the zero-move is the shield's positive evidence, not an omission.

Re-scoped arms (all four per chunks/C07.md "Pending test-round scope"):
`test_cf143_naming_flip.py` is now res=-level per-cluster truth — gpu-ai
overlay-merged render: limits EXACTLY {amd.com/gpu-8060s: 1} (null retired
the bare key), explicit requests mirror present; gpu-cluster render: bare
{amd.com/gpu: 1} INTACT, APU name absent (the shield proof); values-level:
the chart's tree-global bare claim + its WHY comment pinned, APU-name live
lines confined to the gpu-ai overlay file, R9700 nowhere (charts/radiance
pre-allowed for C02) — realized-prose + tools-sidecar legs carried
unchanged. `amd-gpu-naming.sh` n2 = overlay flip + null + chart claim-line
untouched (env-gated same-wave guard extended: before/after `git show`
proves the claim line's ZERO-DIFF at landing; verified biting on the
uncommitted tree and rejecting a bad sha; runs green without the env with a
loud skip); n3 = AC4 per-cluster sweep (bare ONLY the chart default, APU
ONLY the gpu-ai overlay, R9700 nothing, services/gpu claim-free — comments/
fixtures exempt as before); `test_provenance.py`'s renovate-window join
flattened (mechanical, the round-1 form TypeErrors into str.join; the dev
proved the flattened replay passes all three assertions on the shipped file
— same bug fixed pre-emptively in charts/radiance/tests/test_renovate_
ledger.py, same form, no bar moved; the same round gave radiance_testlib a
C02-named chart_values_text() reader so missing-chart legs assert instead of
tracing FileNotFoundError — message-quality only, no semantics).

Posture after this round: `charts/amd-gpu/tests` 15/15 PASS · naming-flip
6/6 PASS · `amd-gpu-naming.sh` PASS (n1-n5, guard env-gated) · off-parity
3/3 PASS · `charts/llama-swap/tests` residuals 5 = test_radiance_peer T1/T3
+ test_coexistence_wiring ×3, ALL naming C04-era absences (peers.radiance /
charts.radiance / radiance service block / radiance skip-comment) — none
touches the C07 overlay, no further re-pin due; the §12 table's C07 row is
GREEN from here.

### 12.3 C02 landing round — the missed cross-suite grep, and the class law (test session, 2026-11-12)

Second C07-era miss, same root cause, recorded so a third cannot hide: the
C07 landing round re-pinned THREE of the four files touching the flipped
names (test_provenance window form, test_cf143_naming_flip, amd-gpu-naming.sh)
but missed `charts/radiance/tests/test_resource_name_identity.py::
test_pools_are_disjoint_and_llama_swap_owns_the_apu_name`, whose round-1 grep
read charts/llama-swap/values.yaml for a LIVE `amd.com/gpu-8060s: 1` line — a
shape owner B1/D21 forbids and which stood mutually exclusive against this
suite's own naming_flip chart-stays-bare bar (passing one re-reddened the
other; the C02 dev proved it deterministically and coord routed it).

Re-pin (the only arm that moved): owner-ask verification now reads the
gpu-AI overlay-MERGED llama-swap render at res= level (limits EXACTLY
{amd.com/gpu-8060s: 1}, the ledger's 1586 pool joined to the constant by the
same assert) and the gpu-cluster render's intact bare {amd.com/gpu: 1} — the
per-cluster shield asserted at the ONE level both suites can share; the
ledger 1586!=7551 disjointness legs carry unchanged. A sanctioned
cross-surface sys.path read of charts/llama-swap/tests makes the join (the
testlib resolves its own renders; no logic copied). `LLAMA_SWAP_VALUES` left
the testlib with its last consumer. Bar after: charts/radiance/tests
39 passed / 2 skipped (the standing C04-witness skips) / 0 failed — total
collected 41, the round's "+1 routed leg" arithmetic in the hand-off counts
assertions, not files.

CLASS LAW for every later landing round on this ticket (and the honest
generalization of §9.8's re-baseline cadence): after ANY surface-placement
move (chart<->overlay, file<->file, name<->name), enumerate and run ALL
suites whose arms READ the moved surface — grep the suites for the moved
literals (`amd.com/gpu`, pool names, ids) — not just the files the routed
list names. Here that set was {test_cf143_naming_flip, amd-gpu-naming.sh,
test_provenance, TEST-wide grep}: the grep step was skipped and it cost a
round. C04/C05/C06 landing rounds: run
`pytest charts/llama-swap/tests charts/radiance/tests charts/amd-gpu/tests`
+ `bash tests/services/amd-gpu-naming.sh` + bare surface.sh as ONE bar,
whatever the routed item list says.

### 12.4 C04 capture provenance + C05 landing round — the radiance era binds the last routed legs (test session, 2026-11-12)

**C04 golden re-capture (the note the C04 landing round deferred here, §12.1
pattern; capture itself was the dev's paired obligation, §1/§11 route):**
`golden/gpu-ai.config.yaml` 38944 → 39177 B at commit 1cada6d63 — the diff
vs the C01 capture is EXACTLY +10/−0 lines, the `peers.radiance` block
(proxy / one-id models / timeouts 30+1800 / filters.setParams priority? 5),
verified by `git diff --numstat` at this round. The §9.26 column-0
preload-ruling annotations are preserved at their hooks anchor: 8 lines
before, 8 lines after (T4's exempted layer). Fidelity: the peers subtree now
mirrors the two-peer render (strata byte-stable + radiance, equal to the
sibling evidence by test_radiance_peer T3); the gpu golden untouched.
`test_vllm_peer` T4 + the parity era legs stayed green across the capture —
the wave-law intermediate {strata} was sanctioned precisely so each capture
lands one clean step.

**C05 landing round (coord-routed):** one arm re-pinned —
`test_catalog_contract::test_c05_no_phantom_catalog_entries` gains the
radiance allow-list family, mirroring the cf-105 vllm_routed leg EXACTLY:
served wire ids read from the RENDERED peers.radiance.models (never from the
catalog), catalog rows admitted by key-equality or modelID-carrier (the D7
-urgent/-low class aliases of the same wire model), self-emptying if the
peer ever leaves the render. The vllm leg itself stays as written — since
C01 it reads the empty wire set (peers.vllm is gone from the render) and the
commented rows are out of the parsed map, the documented dormant behavior,
not drift. Bar: 495 passed / 9 skipped / 0 failed — the pre-C05 posture,
restored with the trio live.

**Skipped-then-bound (folded honestly):** radiance's two c04_wiring legs
(the service-subtree sentinel render + the dual-edit guard) flipped
skip→bound-run when C04 landed, and the suite now runs 41 passed / 0 skipped
/ 0 failed; C05's cross-file legs (M8) bind C02's scalars + C04's peer
evidence and passed green at this round without edits. §12's red table:
C05's row is GREEN from here (radiance trio + class/favorited tables + M8
including the CF143_BASE_SHA=0d9b41785 diff-inventory leg, spot-checked
green — loops/overview untouched, the once-per-ticket admits of §12 hold);
what remains designed-red is `tests/notes/radiance-runbook.sh` (T1 names
C06 — the acceptance doc is the last artifact of the plan).

**Deviation adjudication (C05 dev round, its deviation 2 — vllm favorited
rows as prose footnotes):** CONFIRMED against the suite's wording-agnostic
bar, no re-pin. M8-E asserts the retirement shape both ways: zero live
TABLE rows containing qwen3.8-27b-vllm (verified: 0 pipe-lines name the id)
AND the ids still named in pipeline-models prose (SKILL.md "Retired lanes
stay named, never re-listed" line satisfies it — also carrying the naming-
landmine disambiguation the wave's law wants). The needle was authored
placement-agnostic on purpose ("test needle decides exact shape" — here it
decides table-absence + prose-presence, which is exactly the chunk's
live-inventory convention); the dev's text is inside the bar, not around it.

### 12.5 C06 landing round — the last designed-red flips; the flag-position class; deviations adjudicated (test session, 2026-11-12)

**The flip record:** `.agents/notes/radiance-on-target-acceptance.md`
(611 lines) landed and `tests/notes/radiance-runbook.sh` went **5 ok / PASS**
unchanged in its assertions — T1 twelve step-groups 0-11 + AC3 posture +
OWNER-EXECUTED command law; T2 the single shipped-args DRY_RUN block ==
chart serveArgs (43000/200000/8/64 both sides) + gate order; T3 names
block, triple-digest pairing, 9/5/1 higher-wins in runbook AND catalog,
(a)-(e) gates with sysfs receipts + fallback decision tree + request-sum
Pending gate + gfx1201 belt; T4 citations incl. §R6 rows; T5 the full
marker set. With it the ticket's designed-red ledger closes: every suite
this wave wrote is now green on the landed tree (combined §12.3 bar,
§12.5 bottom).

**The flag-position class (routed mechanical repair, two sites):** T2's
step-3 and T3's step-0 section splitters embedded a second `(?m)` inside a
lookahead of a pattern already carrying the global `(?m)` prefix — Python
3.14 rejects inline global flags anywhere but the pattern start
(PatternError at position 47). The arms therefore NEVER RAN during the
designed-red phase: T1's missing-file short-circuit exited the suite before
the heredocs executed, so the crash class stayed latent until the doc
existed. Repair exactly as the dev's replay-proven proposal: drop the
inner `(?m`, pass `flags=re.S | re.M` on those two `re.search` calls; same
section boundaries, same assertions, zero leg semantics moved. CLASS LAW:
an inline group-local flag form belongs mid-pattern; a global inline flag
does not — and any suite whose first legs short-circuit on a missing
artifact must have its heredoc bodies compiled (`python3 -m compileall`
over the PY-heredoc extraction, done at wave-1 write time here but the
regexes only *execute* at green time — so ALSO run the suite once against
a conforming fixture set via the documented env overrides before calling
the contract authored). No other cf-143 suite carries the pattern class
(grepped).

**C06 dev deviations adjudicated (brief items 2-4; closed on record, zero
suite-side, zero doc-side words owed):**
- *deviation 2, 30-minute probe envelope*: chart-equality law holds — T2's
  equality bar is the ARGS block only (flags/values), the probe budget is
  pinned where it lives: charts/radiance/tests
  `test_ac2_probes_are_plain_health_on_8000` (>=1800 s startup envelope,
  /health-only) and runbook T5's `/health startup` + `/v1/models`-probe bar.
  The doc's line-357 sentence documents the render, it is not a second
  source. CLOSED.
- *deviation 3, gate-letter reconciliation*: the doc names step-0's (a)-(e)
  per C06's own list and explicitly cross-references the R6-Q4-5 receipts
  ("Receipt c of the same [numbering]", line 229) — prose marking is the
  doc's idiom; the suite is placement-agnostic inside step-0 (letters +
  sysfs/fallback/decision-tree/request-sum keywords) and asserts the
  belt-and-braces gfx1201 assert separately (T3), exactly as §12 deviation
  5-7 read the two numberings. T3 PASS = reconciliation lands. CLOSED.
  Side note for the dev's next doc touch (not a bar): line 229 cites
  "Receipt c" where line 436's step-7 belt cites "step 0(a)" — the two
  cross-references use different letter spaces of the same reconciliation
  the doc itself explains; a future docs round may align them, the suite
  stays silent either way.
- *deviation 4, the 1.5 GiB misc line*: the chunk's step-6 pinning text
  (pool 42.0 + copy ≈19.3 + slots ≈8.9 + misc ≈1.5 = 60-70 GiB-class) —
  quoted by the doc verbatim (line 378) and nowhere a T5 marker (the
  chunk's marker list names the ladder/66/450-600/120.6 set only). A
  chunk-internal citation, not a suite fact. CLOSED.

**Combined §12.3 final bar (this round, ONE check):** charts/llama-swap
495P/9S/0F · charts/radiance 41P/0S/0F · charts/amd-gpu 15P · charts/vllm
36P · surface bare 9 ok + M1..M8 with CF143_BASE_SHA=0d9b41785 10 ok ·
amd-gpu-naming 5 ok · radiance-tp2 3 ok · radiance-runbook 5 ok — all
green, aislop 100/0/0, bash -n + compileall clean. The whole-plan test
contract is fully bound; only chunk Review/final-review actions remain.

### 12.6 C08 test round — first-party conversion + the MID-ROUND LANE RULING (test session, 2026-11-12; ruling landed 2026-11-12 ~while this round ran)

**Ruling timing, honestly:** this round opened against the ORIGINAL C08
(names-stay, §R7 verdict) and was re-pointed mid-flight at the owner's lane
answer — table-mount rename to the `gpu-r9700` pool with the `-1` suffix
(assembled here so this record stays clean under the C01 zero-stale sweep;
amended chunks/C08.md,
DECISIONS D24 supersedes D23 names-stay). Legs authored pre-ruling against
the old string were adjusted in place (this section is the dated note). The
APU name `gpu-8060s` is FROZEN by the ruling scope — every APU leg kept its
substance; naming_flip's res=-level legs are byte-untouched in meaning.

**2026-11-22 re-pin (2026-11-feat-radiance-multi-instance, C01, owner ruling
D21):** that suffix is retired — the patched ids table now carries the product
field `r9700` and the live pool is `amd.com/gpu-r9700`. This section stays as
the record of the mechanism (table-mount rename = the roll trigger, claim sites
move in one commit, the `gpu-ai-pro-` + product derivation stays what the marketing
string produces);
it names the retired tier only in assembled form, because the C01 zero-stale
arm (`charts/amd-gpu/tests/test_provenance.py`) sweeps `charts/`, `services/`,
`tests/` and `.agents/notes/` for it whole — a test record spelling a retired
pool is the residue that sweep exists to find (the cf-143 D24-era AC4
amendment precedent, same idiom).

**ONE-EDIT-SITE name constants (amended D24 design):** the canonical block
lives in `charts/amd-gpu/tests/amd_gpu_testlib.py` (marked); the bash twins
at the tops of `tests/services/amd-gpu-naming.sh`, `tests/notes/radiance-runbook.sh`
(constants injected into the T3 heredoc via env) and `tests/notes/radiance-tp2.sh`
carry the mirror. `charts/radiance/tests/radiance_testlib.py` and
`charts/llama-swap/tests/test_cf143_naming_flip.py` RESOLVE the python block
(sys.path join — the sanctioned cross-chart read from §12.4), so zero forked
literals exist in tests/** (audited; the pre-C08 pool name survives nowhere
in my files — the sanitizer's historical derivation is described via the
HISTORICAL constant, and the unreachable owner-literal appears nowhere in
the scanned scopes — §R7-Q1 code-constants law).

**Evidence fixtures (both test-session captures, git-add with the landing):**
- `charts/amd-gpu/tests/evidence/pre-c08-deviceplugin-ds.yaml` — the vendored
  render (oracle for T-A parity: args 4-list, image, priorityClassName,
  tolerations, secctx, the THREE hostPaths + byte mountPaths incl the health
  trailing slash, kinds DaemonSet-only = §R7-Q5 zero-RBAC fact).
- `charts/amd-gpu/tests/evidence/pre-c08-amdgpu-ids-rows.txt` — the fetched
  baked-table authority: header+version+EVERY 7551 and 1586 row, byte-verbatim
  from raw.githubusercontent …/v1.31.0.12/cmd/k8s-node-labeller/amdgpu.ids
  (full file sha256 382ef0d5…78 lines… recorded in the fixture header; fetched
  once via curl, never hand-retyped — §R7-Q5 fetch-honesty law). The grave-case
  leg (AC7/T-B(ii)) diffs the shipped 1586 set against THIS; the sanitizer port
  in the testlib reproduces both the pre-C08 derivation (from the baked
  marketing row) and the D24 one (from the exactly-`r9700-1` string) — the
  rename is asserted as a DERIVATION, not a string swap.

**Red ledger at this handoff (designed; each names its C08 task):**

| reds | count | greens when dev C08 lands |
|---|---|---|
| charts/amd-gpu/tests — values-shape-first-party, updateStrategy-absent, ConfigMap+kinds, table-mount subPath leg (T-B i), table content vs authority (T-B ii), minimality+impossible-literal, ledger names/WATCH, Chart floors+lock+tgz+.helmignore, first-party header, vendored-text-absent, strategy-plain/plumbing-dead, zero-stale/placement | 14F/11P | T-A/T-B/D24 (the 11P are the parity witnesses — they must STAY green: conversion moves files, not facts) |
| charts/radiance/tests — claim-equality×2, T-B evidence-comment+NOTES, T-D comment needles | 4F/38P | T-B/T-C/T-D (serveArgs arms are parse-based: T-C reformat cannot break them — audited, zero raw-line readers found beyond the already-ported chart_values_text reads) |
| naming.sh n4 (ledger names) | 1F/4ok | T-B ledger move; n2 env-guard re-proven biting (garbage sha rejected; HEAD rejected) |
| runbook T3 (doc names + patched-table provenance + WATCH) | 1F (T1/T2/T4/T5 green) | T-E docs sweep; T4 resolver extended for R7-Q forms (regression-run clean) |
| tp2 T3 (renamed pool + TP2 RE-VERIFICATION LAW) | 1F (T1/T2 green) | T-E docs sweep (§6/§11 bullet: absent-from-the-minimal-table ⇒ verify-or-ADD before trusting); T2 resolver extended for §R7 |
| green witnesses unchanged | vllm 36P, llama-swap 495P/9S, dashboards 5ok, surface bare 9ok + M8 (incl CF143_BASE_SHA diff-inventory) 10ok | — |

Also adjudicated here: T-E's "M1 re-pin IF it reads the governance header" —
`tests/pipeline-models/surface.sh` M1 does NOT read charts/amd-gpu (grepped:
zero amd-gpu/governance needles) — MOOTED, no arm moved. The two routed
test-file fixes landed: test_trio.py's truncated message restored ("900
chars above it"), n3's :205 phrase rewritten to the D24-present truth.
C04's deferred capture note is §12.4; the pending-name-ruling markers this
round opened with are resolved — the constants blocks stay marked as the
ONE edit site for any future lane move.

### 12.7 C08 dev-round test repairs — the name-strain adjudication + a latent resolver defect the fixture probe caught (test session, 2026-11-12)

Coord-routed trio, mechanical (dev's implementation tree NOT touched):

1. `test_live_names_coherent_or_rename_set_enumerated` re-pinned per the
   dev's library evidence: app-template classes/_daemonset.tpl HARDCODES
   spec.selector.matchLabels to the app.kubernetes.io triple (the live
   `name: amd-gpu-dp-ds` is unreachable by ANY values shape) and names the
   container after the controller identifier — so the all-or-nothing triple
   rule could fit NEITHER strain and its rename branch TypeErrored reading
   the absent `name:` selector. Now: per-object coherence (each of DS name /
   container name = byte-live OR enumerated in the values rename-set — the
   dev's mixed shape, `gpu-ai-amd-gpu-device-plugin-daemonset`-style under
   the prod release + `deviceplugin`, is legitimate and enumerated), the
   selector's invariant asserted as SELF-coherence (matchLabels ⊆ pod
   labels), TypeError-free on every shape. LIVE_SELECTOR_VALUE survives in
   the testlib as marked historical documentation.
2. `test_zero_stale_name_and_new_name_placement`: the scan's allow-set gained
   `charts/llama-swap/tests/` — its own §12.x TEST-SPEC RECORDS name the
   ruling pool as their subject (root `tests/` was already admitted; the
   cross-chart suite dirs are the same record class). The scan factored into
   `name_scope_violations(root)` and a NEW probe leg (`…_teeth_on_synthetic_
   tree`) proves on a /tmp tree the allow-list is still a placement RULE:
   exactly the non-admitted stray reds, an admitted home passes. Old-name
   half confirmed clean on the dev's swept tree (zero hits; the seven-file
   red list this round's §12.6 predicted).
3. The §R7 resolver arms were LATENT-DEAD as the route said (heading is
   `## §R7 —`, regex asked `^## R7`) — one-token `^## §?R7` in both notes
   suites, and the runbook gained the §R7 bare-form arm for tp2 symmetry.
   ADJUDICATION of the dev's citation-shape call (docs used bare `§R7` to
   stay green): fix the resolvers and KEEP the docs' bare form — both bare
   §R7 and row-form R7-Q<n> cites now resolve; docs stay prose-natural and
   dev-side untouched (they are not tests/**). Running both suites against a
   CONFORMING fixture per the §12.5 class law then caught a SECOND latent
   defect of the same family: `r6q_rows()` searched its section with `.*?`
   but NO re.S, so the R6-Q<n>-<row> arm had never actually checked a row
   (the real docs never cite the row form — the green was an accident).
   Fixed with re.S in both resolvers; fixture probes now prove all three
   states: conforming cites (§R7/R7-Q2/R6-Q4-5/RQ4/OQ3) PASS, stale R7-Q9
   REDS by name, real docs stay green. Law restated: the §12.5 fixture-run
   rule exists precisely because green-against-today's-docs ≠ arm-alive.

Bar after: charts/amd-gpu/tests 26 passed / 0 failed (dev-observed 23 +
coherence + placement re-pins + the new teeth probe). The other counts in
the combined §12.6 bar hold unchanged.

### 12.8 C09 test round — the oracle-is-the-defect adjudication, the command-parity authority, and the class law (test session, 2026-11-13)

**The live defect's test-side truth:** C08's "parity, not improvement" executed
PERFECTLY against an oracle that could not witness the bug — the pre-c08
vendored render had no `command:` because the shape was BORN broken at C07
(args-hook emitted args only; the image has NO ENTRYPOINT so args[0] became
the exec path — §D1, D25). Every new leg therefore anchors on a NEW
authority, not the oracle.

**Evidence (AC3, fetched this round, never hand-retyped):**
`charts/amd-gpu/tests/evidence/image-config-1.31.0.12.json` — docker.io
registry API (anonymous pull): tag manifest `docker-content-digest` =
`sha256:6437c74f…` byte-equal the values ledger (config IS the pinned bytes),
config blob `sha256:740b1675…`: `Entrypoint` ABSENT, `Cmd` = FOUR items
(./k8s-device-plugin + the trio), `WorkingDir` `/root/`; plus the
Dockerfile@v1.31.0.12 WORKDIR/COPY/CMD lines (absolute binary
`/root/k8s-device-plugin`; re-confirms the D24 IDS-path COPY law). The testlib
`image_config_authority()` self-checks the fixture and RE-DERIVES
`PLUGIN_BINARY` from WorkingDir+Cmd[0] — the constants and the authority
cannot drift silently.

**Oracle-exception adjudication:** `pre-c08-deviceplugin-ds.yaml` gained ONE
header comment line (the KNOWN DEFECT declaration the chunk authorizes). The
fixture's own §12 law binds DEV and other sessions ("edit outside a test
session is fixture breakage"); this IS the test session and the edit is
header-comment-only — the parsed YAML body is byte-invariant (all oracle-
comparing legs re-verified green the same round). No body change, no
re-capture; the oracle keeps full parity authority for EVERY field except
command/entrypoint semantics, where it is the defect exhibit.

**New legs (all in charts/amd-gpu/tests + notes suite; AC5):**
- `test_container_command_carries_the_plugin_binary` — RED today: command
  absent; green on dev's ONE values key (`command: [/root/k8s-device-plugin]`,
  list form per D25).
- `test_command_and_args_joint_invariant` — RED today (same fix); the §D1.6
  law made executable: BOTH fields, never args-only, command=binary+args=
  4-list split exactly.
- `test_args_are_the_four_plain_items` — the AC5(ii) UNCHANGED-proof anchor:
  green today, must STAY green post-fix (additive change; flags may not
  migrate into command).
- `test_c09_why_comment_rewrites_the_misreading` — RED today: the AC2 token
  set (no-ENTRYPOINT fact, binary-in-CMD correction, absolute path, registry
  + Dockerfile cites, never-live-provenance sentence, the 'trio restated in
  full' misreading GONE, -v=5 + strategy lines survive verbatim).
- runbook T5 additions — RED today naming C09 docs: `Command: /root/k8s-
  device-plugin` receipt, the describe-pod target, the crashloop→pools-un-
  advertised→Pending consequence window, the `not a name defect` clause.
- OPTIONAL witness landed: radiance `test_main_container_stays_command_absent_
  entrypoint_witnessed` — GREEN today and forever (its image HAS Entrypoint
  [radiance], §D1.5; the C09 fix is container-specific; the leg exists to
  catch a consistency-copy regression). Suite now 43P/0S/0F.

**n2 dual-wave shape:** accepted file-set matcher now knows WAVE-A (C07/C08:
chart+radiance+services as one commit) and WAVE-B (C09: chart values + the
runbook doc). WAVE-A re-proven against the REAL C08 commit a81989b47 (incl.
the llama-swap claim-line zero-diff sub-check); WAVE-B exercises the same
matcher code and is proven at review with `AMD_GPU_FLIP_COMMIT=<C09 sha>`;
teeth re-verified (non-matching plans commit REDS, garbage sha REDS).

**CLASS LAW for every future conversion/parity capture:** a parity-vs-oracle
leg MUST ENUMERATE `command` (and Entrypoint semantics) explicitly — silence
in an oracle is evidence of NOTHING; before trusting any args-only rendered
shape, demand image-config ENTRYPOINT evidence (the §D1.6 pair: command
absent ⇔ Entrypoint present). Parity against a source that has never run
live is faith, not testing — "the oracle is the defect" is now a named
failure mode, and the live-verification step (AC7, owner-run) is part of
every conversion's definition of done, not an afterthought.

Red ledger this round (all name C09, zero crashes): charts/amd-gpu 3F/26P
(command, joint, why-comment) · radiance-runbook T5 RED (doc tokens) ·
everything else HOLD-green (radiance 43P, llama-swap 495P/9S, vllm 36P,
naming 5ok, tp2 3ok, dashboards 5ok, surface 9ok bare + 10ok M1..M8 w/
CF143_BASE_SHA).

### 12.9 C10 test round — the carrier moves to per-cluster ADDs; the valuesObject layer becomes a test subject (test session, 2026-11-13; LIVE OUTAGE: llama.spencerslab.com down since 01:52:09Z)

**Why this round exists:** D21's B1 carrier (tree-global chart claim + overlay
`null`) is dead — §D2's live evidence pair: the null is PRESENT in the
ApplicationSet generator values and ABSENT from the generated Application's
`spec.sources[].helm.valuesObject` (death in the controller's merge chain,
appset-charts.yaml:120-122 candidates); helm ALONE honors it (§D2.6.2-4) — so
every prior proof of "the bare is retired" was made one layer below
production. Consequence live: the chart bare survives on gpu-ai, the node's
bare pool sits at capacity 0 (kubelet retention, §D2.2), and the Recreate
pod is Pending-forever — the router outage. D26 keeps D21's INTENT verbatim
and moves the CARRIER: chart ships claim-less; gpu adds bare (limits-only,
byte-law), gpu-ai keeps the 8060s ADD (mirror stays), the null dies with its
false prose.

**The projection helper (ONE site):** `llama_swap_testlib.project_valuesobject`
+ `render_via_projection`/`projection_main_container` — umbrella render →
per-app values → recursive nil-drop (the documented mergo model of the
chain) → helm. Cited to §D2/D26 with the evidence pair right in the block
header. This is the suite's first leg-layer that models the CONTROLLER side
of the GitOps chain; claim-shape law is asserted here or not at all.

**Red ledger (designed; each names the dev's C10 edit that greens it):**

| leg | state | greens when |
|---|---|---|
| `test_cf143_naming_flip::test_gpu_ai_valuesobject_projection_claims_only_apu` (AC3 leg A) | RED — projection shows the exact live broken pair `{amd.com/gpu: 1, amd.com/gpu-8060s: 1}` | chart claim-less (AC2.1) |
| `test_cf143_naming_flip::test_no_retirement_instructions_survive_the_chain` (AC3 leg C, render+text) | RED — the `: null` line + its generator-value footprint | null deleted (AC2.3) |
| `test_cf143_naming_flip::test_chart_default_is_claim_less_with_carrier_why` (AC2.1 arm FLIPPED from 'stays bare') | RED — `values.yaml:1055` still live | chart claim-less + WHY rewrite (per-cluster/gpu-8060s/single-naming/ADD/positive-integer needles; THE CLAIM IS TREE-GLOBAL must DIE) |
| naming.sh n2 (null-absent + gpu-ADD + claim-less chart needles) | RED naming the inert null | AC2.1-.3 |
| naming.sh n3 (bare site = ONLY services/gpu; chart claim-free) | RED naming `charts/llama-swap/values.yaml:1055` | AC2.1+.2 |
| radiance-runbook T5 ×5 needles (count-0, Insufficient amd.com/gpu, valuesObject diff, step-3-≠-router, 65.158/59.92) | RED | AC5 doc sweep |

**Green both directions (shield witnesses — NOT red bait):** gpu helm-render +
`test_gpu_cluster_valuesobject_projection_keeps_bare_only` (leg B: limits
`{amd.com/gpu: 1}`, requests cpu/memory only — byte-identical across the
transfer; if either reddens, a cluster lost its only claim), the
helm-merge-level gpu-ai arm (documents what the old proof showed and why the
layer lied), realized-prose/tools-sidecar/strata byte-laws, golden
byte-stable (pod resources are not in the ConfigMap — untouched by design).

**n2 matcher:** three accepted shapes — WAVE-C (C10 carrier: chart + BOTH
overlays + runbook, one commit; a split ships a zero-schedulable-claims
window), WAVE-A (C07/C08), WAVE-B (C09); matcher routing verified against the
REAL commits (a81989b47→A, b1def8d1f→B, plans-HEAD→NONE; bogus→reject).
WAVE-C carries the TRANSFER check (chart bare N→0 AND services/gpu 0→M>0 in
the same commit); WAVE-A/B keep the zero-diff check — only WAVE-C may move
claims. `AMD_GPU_FLIP_COMMIT=<C10 sha>` at review proves it once the tree
needles clear.

**AMENDMENT — C10 dev-round repairs (test session, 2026-11-13, same round
continuation).** The three red ledger rows above cleared against the dev's
landed carrier move; the clear also repaired three TEST-SIDE defects the
red-first phase had masked:
1. The ADD needle in the WHY group carried a literal 0x08 (backspace) byte
   instead of `\b` — corruption MY patch layer introduced (python-in-bash
   double-quoting ate the escape); no text could ever match it. Repaired to
   `(?i)\badd(ed)?\b`; byte-audited (`cat -v`/0x08-count = 0) across the
   file. Class lesson: a patch that rewrites regexes gets a byte-level audit,
   not only a compile.
2. The remaining WHY needles got wrap-safe comment-prose normalization
   (the dev's block legitimately wraps "positive / # integers"; needles now
   join comment lines before matching). Dev text was never wrong; the needle
   was brittle — recorded so nobody 'fixes' the comment.
3. **Off-parity re-baseline happened** — superseding §12.2's "dissolved"
   state for C10: AC2.1's claim-less chart default moves the default render
   by EXACTLY the transferred 2 lines (`            limits:` +
   `              amd.com/gpu: 1`, fixture 1794→1792), proven by raw diff
   BEFORE re-capture and enumerated in `evidence/off-parity/PROVENANCE.md`
   (era chain). requests cpu/memory byte-identical; zero other lines moved.
   The byte arm + the sanctioned-growth structural arm both re-ran GREEN
   against the new baseline with the same-set law intact; the §12.9
   shields-line above stays true for the GOLDEN ConfigMap (pod resources are
   not in it) — the claim-less era note lives here and in the testlib
   BARE_GPU_CLAIM comment (amd-gpu testlib :48 synced).
Absorbed-leg rows made explicit: pre-C10 `test_main_container_claims_named_
apu_pool` (null-retire rationale) folded INTO
`test_gpu_ai_helm_merge_shape_keeps_apu_only` (assertions preserved, the
false reasoning replaced by the "this layer lies" note);
`test_chart_default_claim_stays_bare_with_why` BECAME
`test_chart_default_is_claim_less_with_carrier_why` (D26 carrier flip — the
inverse law, same file). n3's success message stale-since-C10 wording
("ONLY the llama-swap tree-global default") fixed to the services/gpu
carrier — the :205 nit's class. Bar post-repair: llama-swap 498P/9S/0F
(the three table reds cleared, +4 new arms vs the pre-C10 baseline),
naming 5 ok bare, runbook 5 ok (dev's doc landed all T5 needles), rest per
§12.9 — combined below.

**FIX ROUND (review r1, test lane — 2026-11-13, HEAD 698af3b78 + uncommitted
docs fix).** Dispositions: MAJOR-1 closed doc-side by dev (ns default +
sources[1]) and PINNED test-side — T5 gained the owner-facing COMMAND-SHAPE
leg: `-n default get application` must exist, `sources[1].helm.valuesObject`
(jsonpath form) must exist, any kubectl line commanding `-n argocd` REDS, any
`sources[0].helm` token REDS; prose WARNING about the wrong forms stays
allowed (the doc must keep explaining the trap). Teeth proven on a /tmp copy
with the exact pre-fix command restored — RED naming the namespace pin, tree
doc GREEN. MINOR-1: naming.sh headers (file-wide carrier paragraph, n2
header + (a)-bullet, n3 law list) rewritten to the C10 carrier truth — the
DEAD null-retirement/tree-global-bare law no longer appears as current in any
comment; assertions byte-untouched, 5 ok bare before and after; the stale
"off-parity moved ZERO lines" phrase in n3's header corrected to the C10
2-line re-baseline (supersedes §12.2's dissolved-state claim for C10 — the
cadence RAN this time). NIT-1: WHY needles SCOPE-TIGHTENED — the per-cluster/
gpu-8060s/single-naming/ADD/positive-integer pass now reads only the comment
run at the resources key (above or immediately inside the block; the dev's
C10 WHY sits under the key), so :3's unrelated "per-cluster" cannot
backfill the law; absence-pins (TREE-GLOBAL dead sentence, zero live claim
lines) stay whole-file by nature. NIT-2 (dev-lane wording, doc uncommitted
here) no test action; NIT-3 cosmetic, corrected-by-parenthetical stands.
MINOR-2 (strata :1348-1354 aged prose): frozen region by C04/AC4 byte law —
correctly NOT edited by dev; pointer lives in this ledger + rides the
cutover deletion scan (coord Deferred-line, review concurs).

LAW LINE (owner-facing commands, §12.x list): *a runbook command is RUNNABLE
SHAPE, not vocabulary — pin namespace + resource + index (`-n default get
application X` / `sources[1].helm.valuesObject`) and RED the known-wrong
forms; a needle that greps only the word valuesObject watched a dead command
ship.* The §12.8/§12.9 "one layer below production" class now has its third
sighting: a doc command is production for the human at 3am.

**CLASS LAW (§12.x list, the C09 §12.8 law generalized):** *a per-cluster
values override that RETIRES an inherited key must be proven through the
ApplicationSet→Application valuesObject layer — a helm-only proof is not
proof.* Parity/render legs asserting a deletion must run through
`render_via_projection`; any future overlay `null` (or `0` for an extended
resource) is a silent no-op the projection legs catch at authoring time.
Corollary for oracles: capture or model at the layer PRODUCTION renders at
(§12.8's "the oracle is the defect" — one class, two sightings: command-less
oracle C09, null-honoring helm layer C10).

**Bar (this round, pre-dev):** charts/llama-swap 492P/9S/3F (the table's
naming_flip reds only) · radiance 43P/0F · amd-gpu 29P/0F (C09 legs green
since b1def8d1f) · vllm 36P · surface bare 9 ok + M8 (CF143_BASE_SHA) 10 ok ·
tp2 3 ok · dashboards 5 ok · naming n1/n4/n5 green, n2/n3 red (table),
bare run exit≠0 BY DESIGN · runbook T1–T4 ok / T5 red (table). Post-dev the
combined §12.6-style bar returns fully green with WAVE-C proven.

### 12.10 C11 test round — applet-GRAMMAR vs image family; the NON-FLIP class (test session, 2026-11-13; LIVE defect round 3: radiance fetch-init CrashLoop)

**Defect summary (D27/§D3b):** `sha256sum --check` at charts/radiance/values.yaml:346
is GNU grammar inside a BusyBox image (curlimages/curl:8.23.0, live banner
BusyBox v1.37.0; hash applets short-options-only, getopt32 "scwbt") -> exit 1
-> set -e -> touch-marker unreachable -> CrashLoop (restartCount 6). Download
COMPLETE (resume offset == ledger size); bytes never hashed. Authored at C02;
vocabulary legs (tokens present) never checked grammar against the image's
applet family — survived four review rounds. Class law at the bottom.

**Constants (ONE site, radiance_testlib.py, cited §D3b/D27):**
BUSYBOX_FAMILY_REPOS (curlimages×2, alpine×2, busybox), INIT_IMAGE_ID_SEED
(sha256:3fb7e13e… live imageID forensic anchor), HASH_APPLET_RE
(md5|sha1|sha224|sha256|sha384|sha512)sum, token needles for AC1's portable
equality (EQ_GATE_TOKENS / NEQ_TEST_TOKENS / MISMATCH_ECHO_TOKENS —
plain-substring, quoting-layer-proof after two str.join/escaping bites this
round), REJECTED_GATE_FORMS (--check/--status/-cs/-c -s — D27 rejections stay
rejected).

**New legs (charts/radiance/tests/test_render.py, red-first):**
| leg | today | greens when |
|---|---|---|
| `test_ac2_staging_image_identity_pinned_and_digest_ledged` | HALF-GREEN/HALF-RED — family pin passes (curlimages ∈ set); the 64-hex digest-ledger comment beside the init image block is ABSENT (AC4.3) | dev adds the ledger comment (seed 3fb7e13e…) — the applet premise becomes PINNED, not tag-inferred; a swap OFF the family set reddens the premise assert on purpose (forces re-ruling, the ban never passes vacuously) |
| `test_ac2_staging_grammar_matches_the_init_image_applets` | **RED** — `--check` on a hash-applet line (long-option ban + rejected-form census fire on exactly the live line) | AC1's equality (no flags at all on the compute line) |
| `test_ac2_staging_checksum_gate_is_the_portable_equality` | **RED** — no compute line | AC1 shape: `actual=$(sha256sum "$PACK" | cut -d' ' -f1)` + `[ "$actual" != "$LFS_SHA" ]` + MISMATCH echo naming expected=/actual= + `exit 1` strictly BEFORE `touch "$MARKER"` (loud-failure as RENDER-SHAPE ordering; missing-file needs no guard — empty stdout ≠ 64-hex, the D27 adjudication). Runtime EXECUTION proof belongs to CI/on-target AC6 — no docker daemon in agent sessions; stated, not faked. |

**n2 NON-FLIP class (AC4.4, WAVE-C chain extended):** a commit touching NO
carrier file (charts/llama-swap/values.yaml, services/gpu/ai overlays,
charts/amd-gpu/) AND leaving the claim-line census
(`amd.com/gpu*:<positive-int>` lines, per touched file, before vs after)
UNCHANGED is accepted as NON-FLIP — C11's radiance edit moves zero claim
lines. Teeth synthesized three ways: C11-shape commit → NON-FLIP accepted;
same-file commit that drops a claim line → census DIFF → REJECTED; carrier-
touching commit → NON-FLIP unavailable, wave shapes still mandatory (A/B/C
re-proven on the real shas this round: a81989b47→A, b1def8d1f→B, 698af3b78→C
— all PASS; review runs `AMD_GPU_FLIP_COMMIT=<C11 landing sha>` expecting
`ok: n2 … NON-FLIP …`). No WAVE-E by design (D27: rot-per-doc-fix rejected).

**Runbook/TP2 verification (AC3/AC4.6):** runbook-suite needle audit —
`sha256sum` appears only as bare literals (T5 @514 / marker-set), ZERO
needles quote `--check`, so the :383 portable-gate re-word is **VERIFIED-NIL
for the suite** (dev keeps the literal `sha256sum` in the sentence — AC3);
tp2 has zero sha256sum/claim sites (plan grep + this round's re-check) — out
of scope, no edit, class law re-recorded there by C10 already.

**CLASS LAW (§12.x list, third sibling of §12.8/§12.9 — and the one D27
names the product):** *a container image's coreutils-applet FAMILY is part of
the CONTRACT: long options require a GNU-family image; vocabulary legs
("the token is present") never prove grammar ("the option parses"). Suites
guarding shell embedded in values must gate on IMAGE IDENTITY (family set +
digest-ledger pin) and OPTION GRAMMAR (parse the rendered script line-by-
line), and must refuse to pass vacuously when the image premise changes.*
The defect's own lineage proves the cost: authored at C02, four review
rounds green, because every leg checked what the script MENTIONS, never how
the pinned image PARSES it. Corollary (NON-FLIP): the same-wave guard
classifies by CLAIM CENSUS, not by file list alone — grammar/doc waves must
be provably claim-neutral to be accepted, and any claim move still needs a
real wave shape.

Bar at this handoff (red-first, per-leg): radiance 43P/3F (the table),
llama-swap 498P/9S/0F, amd-gpu 29P, vllm 36P, naming 5 ok bare + A/B/C live
re-proofs + synthetic NON-FLIP teeth, runbook 5 ok, tp2 3 ok, dashboards
5 ok, surface 9 ok bare / 10 ok explicit M1..M8 — all witnesses HOLD; dev's
AC1 edit + AC4.3 ledger line flip the three radiance reds together.

### 12.11 C12 test round — the budget-line class; 64→96 re-pins + the host-tuning note suite (test session, 2026-11-13; LIVE defects round 4: OOM-at-64 + 5.1-tok/s decode; D28)

**Receipt provenance (why 96, not a vibe):** the shipped `guaranteedMemoryGi: 64`
could NEVER hold the profile — the engine PRINTS its own budget and report 2
states it: pool 42.70 + `--kv-resident` host mirror ≈32 + arena 2.00 +
placement 1.18 + staging = `pinned by this process 71.04 GiB` against a 64.00
cgroup → `startup stopped: out of memory`. The owner's out-of-band 94 boots and
SERVES but is drift — 94∉git, and the next sync re-applying 94 is the failure
mode AC6 closes. 96 = D17's OWN documented ladder ceiling, receipt-anchored
(71.04 + ≥4-GiB-free rule + ~21 GiB burst headroom). The init-CPU raise
200m→1000m rides §D4's measured law (busybox sha256sum single-threaded, no
SHA-NI, live 0.2000 core + io PSI 0 ⇒ CPU-quota-bound: 200m = 30–70 min,
1000m = 8–23 min, >1 core pointless); separable one-line revert, ship the raise.

**Honesty ledger (sibling of §12.10's):** the defect was AUTHORED at C02/D17
and survived every review round because the suite (and the plan) checked the
comment's VOCABULARY (derivation present, ladder present, handshake present) —
never the ARITHMETIC against the engine's printed tiers. D28 names the deeper
slip: RQ1's VERDICT said verbatim "don't plan off any per-token figure; the
receipt prints it" — and D17 planned off per-token figures anyway.

**Red ledger at this handoff (all name C12; the C11 trio is GREEN since its
landing — radiance baseline was 46P/0F):**

| leg | today | greens when |
|---|---|---|
| `test_render::test_ac2_guaranteed_pair_with_named_pool` | RED — want memory 96Gi vs rendered 64Gi (constants-driven) | AC1 scalar edit in values.yaml |
| `test_render::test_ac2_init_container_is_guaranteed_too` | RED — want cpu 1000m vs rendered 200m | AC1 init-CPU knob (SEPARABLE — if the owner holds 200m, this leg reverts with the knob, one site) |
| `test_serve_args::test_ac3_scalar_splice_is_single_source` | RED — `app-template.guaranteedMemoryGi` 64 ≠ SCALARS 96 | same scalar edit |
| `test_serve_args::test_scalars_commented_with_the_arithmetic` | RED — no `71.04`, no `6.3`, no "prints … own budget", no ceiling/receipt mark | dev's WHY rewrite (C08's 19.3/8.9 + class-median basis REPLACED per AC4 — recorded supersession, not a weakening: the new arms are arithmetic the live boot proved) |
| runbook **T2** | RED — "never states the 96 (receipt-anchored guaranteedMemoryGi) scalar" | doc fold at :189-class sites (teeth: conforming fixture GREEN, tree RED; `96 ?Gi` cannot match strata's 64Gi lines) |
| runbook **T3** | RED — gate (b) lacks the `6.3` term | step-0(b) rewrite `96+64+6.3 > 125.08` |
| runbook **T5** | RED ×3 — UP-pair, DOWN-pair/22.8, tens-of-minutes envelope | :362-369 + :394-395 + :471 folds (the old 65.158/59.92/4.08 pins were SUPERSEDED by AC1's new sums, not deleted silently — the docs may keep them as §D2.4 history; the suite no longer prices the dead pair) |
| **NEW** `tests/notes/radiance-host-tuning.sh` T1–T4 | RED ×4 — file absent (the designed shape) | dev lands `.agents/notes/radiance-host-tuning.md` per AC2 |

**Host-tuning suite (T1–T4, notes-suite idiom):** T1 posture/provenance + the
citation resolver over THREE sources (RQ→RESEARCH `^## RQn —`, §D→EXPLORE
`^## §?Dn`, D-note→DECISIONS ledger), shipped with its own three-state
fixture-probe INSIDE the leg (conforming cite green, stale cite red, then the
real doc through the proven-live path — §12.5/§12.7 applied from authoring;
the probe caught a real SyntaxError in the T4 POSTURE pattern during this
round — proof the harness earns its keep). T2 fifteen AC4 tokens in
heading/numbered-item form (lookbehind bars `LimitMEMLOCK`-style prose
matches), AC2 order enforced, + boot-param paste strings (`amd_iommu=off`,
`amdgpu.lockup_timeout=30000`, `ttm.page*`) + printed-112.00-as-authority +
§PROTOCOL's budget-line arm (`pinned …` vs `limit ≥ pinned + 4`). T3 the
owner-executed marker law extended to HOST writes (systemctl mutations,
cpufreq, echo/tee→/sys|/proc|/etc, swapoff -a, modprobe, grubby) — marker on
same/previous line, kubectl-exec barred outright; marker/hash-bypass mentions
must be owner/human/prohibition-framed. T4 two-doc coherence: note × runbook
must BOTH carry the corrected iommu posture, the tens-of-minutes envelope and
the 71.04/96 arithmetic, and NEITHER may re-state `iommu=pt` as the live
requirement without a correction word — the exact class that bit (runbook
gate pt vs live host off; off is the SUPPORTED posture for the host-staging
path, gate wrong). Teeth: all four legs proven red-on-stale-fixture and
green-on-conforming (/tmp harness, RAD_TUNING/RAD_RUNBOOK overrides).

**naming.sh (deliverable 6): NO re-pin — CONFIRMED.** C12 touches zero carrier
files and moves zero claim lines (`amd.com/gpu*:<pos-int>` census unchanged by
the memory/cpu fold), so `AMD_GPU_FLIP_COMMIT=<C12 sha>` takes the NON-FLIP
path. Witnesses this round: LIVE on plans commit 9248151c9 → `ok: n2 … NON-FLIP
…`; synthetic C12-shape commit (radiance values comment + doc, no claim move) →
NON-FLIP accepted; the C11 census-reject and carrier-reject teeth untouched.

**AC3/TP2 verified-nil:** `tests/notes/radiance-tp2.sh` carries ZERO
iommu/zram/O_DIRECT needles (grep this round) — AC3's :254 + §3 pointer lines
ride no re-pin; re-check tp2 3 ok after dev lands (expected).

**CLASS LAW (§12.x list — D28's law as a test rule):** *before shipping a
memory scalar, SUM the tiers the engine prints and compare to the pod limit —
a limit below the printed pinned budget is a DEFECT, not a ladder step.* The
budget line is a LEG, not a vibe: §PROTOCOL's `limit ≥ pinned + 4` check is
suite-pinnable (T2), and the two-doc coherence arm (T4) exists because a
gate stated in two docs that disagree is worse than either doc alone —
vocabulary-not-arithmetic is §12.10's class seen from the sizing side: legs
that check which NUMBERS APPEAR cannot catch numbers that are WRONG.

Bar at this handoff (red-first): radiance **42P/4F** (the table; the C11 trio
landed green), llama-swap 498P/9S/0F, amd-gpu 29P, vllm 36P, naming 5 ok bare
+ NON-FLIP witnesses, runbook **T1/T4 ok + T2/T3/T5 red-naming-C12**,
host-tuning 4 red (absence) — tp2 3 ok, dashboards 5 ok, surface 9/10 ok
(combined below); dev's AC1 values edit + the three doc folds flip the named
legs together.

### 12.12 C12 amendment re-point — the 110 owner ruling + the five §D6 truth corrections (test session, 2026-11-13, mid-round; dated-marker law, C08 precedent)

The owner's batched answer landed while §12.11's round was in flight: shipped
value **110 GiB, "110 GiB (your figure)"** (D29 — supersedes D28's 96 ceiling
AS THE VALUE ONLY; §12.11's 96-era rows stand as history, append-only). Also
§D6 (scout round 7) FALSIFIED five of the drafted AC2 checklist truths. This
section records the re-point; the amendment block of chunks/C12.md governs.

**Moved (96→110 + §D6.2 sums, one site each):** testlib SCALARS comment/value
(the 110 provenance paragraph: owner ruling over the plan's 96; 110 =
STRATA's own limit envelope §D6.1; slack 110−71.04=38.96; UP 110+64+6.3 =
180.3 > 125.08; DOWN 110+4.125+1.158 = 115.28, 9.80 free; the live 94 is
LIMIT-ONLY req-64 ⇒ pod is BURSTABLE right now — the 110 PAIR restores
Guaranteed at sync, AC6); the arithmetic leg's needles (`71.04`, owner-ruling
mark, up-pair incl. Pending, down-pair, `38.96`+`≥4` computed-slack pairing,
prints-its-own-budget kept); runbook T2 scalar needle — **now scope-aware by
necessity**: unlike 96, bare `110Gi` ALREADY exists as STRATA's limit
(doc :117/:195, llama-swap values:1319-1325) — the needle requires the
`guaranteedMemoryGi` context line-local (teeth: a bare-110 injection stays
RED; reverting BOTH 110 statements redds T2); runbook T3 step-0(b) now
demands BOTH sums in the gate section (UP strict/180.3 alt, DOWN
115.28|110+4.125); runbook T5 UP/DOWN pairs + `9.80` (22.8 was the dead
96-draft figure). The four radiance pytest legs unchanged in SHAPE (all
constants-driven): they now red at 110/180.3/115.28/38.96 — same dev edits
flip them. naming: C12 STILL touches zero claim surfaces — NON-FLIP path
LIVE witness this round: the amendment plans commit
1aceb102f classifies as NON-FLIP (no carrier file, census unchanged).

**The five §D6 truth-correction arms (folded into host-tuning T2 — "a suite
that blesses a falsified remedy is §12.10's class from the other side"):**
LINK must carry the `TargetSpeed` discriminator + the REPRINTED/proven-
downgrade fact, and re-stating retrain-vs-luck as OPEN (without a correction
word) REDS; GOVERNOR must carry a PERSISTENCE ROUTE (cpupower.service/
systemctl enable/tmpfiles/udev/tuned/tlp/kernel param) + the did-not-persist
truth, and any `frequency-set` without the reverts-on-reboot disavowal REDS
(the runtime-write remedy was live-falsified: host reads performance NOW yet
the fresh-boot report printed powersave); MEMLOCK must carry the corrected
probe (`crictl ps → inspect .info.pid → /proc/<pid>/limits`), the PAUSE-
SANDBOX attribution of the ×8 figure, the container truth `8.00 MiB`, and
the node-lane-only adjudication (no PodSpec rlimit/no containerd
default_ulimits; precedent strata-host-prep-gpu-ai.md:115-118) — attributing
16787369984 outside sandbox-context REDS; DIO-NGRAM must carry the kill-sum
`118.72` + the dead-verdict + the real options (stay-4KiB-spans vs XFS/ext4
move — storage lane, not a chart value) + the measured `3.42` GB/s (< the
runbook's own ≥5 gate), and selling `--ngram-placement ram` without dead-
context REDS; IOMMU must name the GATE WRONG + carry the `amdxdna`/NPU side
effect. §PROTOCOL's budget line gained the 110-era terms (71.04/110/38.96).
Teeth (all RED naming the family): openlink, runtimegov, ramtier, sandbox,
nosidefx; conforming note GREEN T1–T4 (fixture rewritten to the corrected
truths first — dev writes THESE, not the draft).

**Suite self-defects caught by the fixture-probe THIS round (§12.5 earning
rent, twice):** (a) the HOST_WRITE arm's `(reboot|shutdown)[ \t]` matched
PROSE ("across the reboot (", "reboot at 49% busy") — tightened to the
command shape `reboot|shutdown( now| -flag|EOL)`: a mutation-detection arm
that fires on narrative makes dev mark PROSE and de-values the marker law;
(b) the resolver's DECISIONS-ledger regex required a bullet — D29 was folded
as a wrapped entry whose date line starts indented without `- ` →
bullet-optional now. Both classes: an arm's own vocabulary-vs-shape problem
— the conforming fixture is what surfaces them before dev round.

**Ledger updates to §12.11's table:** its "96-based" rows are the superseded
draft state (value ruling + sums moved here); the red-first SHAPE is
unchanged — 4 pytest legs, runbook T2/T3/T5, tuning T1–T4 absent-file;
witnesses unchanged (498P/9S, 29P, 36P, naming bare + NON-FLIP, tp2 3 ok,
dashboards 5 ok, surface 9/10 ok). `AMD_GPU_FLIP_COMMIT=<C12 landing sha>`
expectation unchanged: NON-FLIP (110 changes memory, not claims).

**LAW LINE (§12.x list):** *when a live probe falsifies a checklist truth,
the suite that pins the family must move with it — pin the CORRECTED claim
(the discriminator, the persistence route, the probe method, the kill-sum),
not merely the family NAME. Vocabulary legs survive falsification of the
thing they name: T2 checked LINK/GOVERNOR/MEMLOCK EXISTED while five of
their drafted remedies were being disproven on-node (§D6).*

### 12.13 C13 test round — same-wave figure move + the §D7 sync-guard arms (test session, 2026-11-13; docs micro-round, wave 10)

**What moved with what (the rule this round exists for):**
| corrected prose (dev's wave) | arm that moved in the SAME wave (this round) |
|---|---|
| runbook :415 / tuning :331 / values :385 "8–23" → **~5.8–13.6 min @1000m** (= 30–70 ÷ 5, §D4's own bound, D30(6) — the drafted 8–23 was §D4.4's UN-QUOTED counterfactual, an unthrottled core on a full-feed disk, re-used as if cap-bound, ~1.5× wrong) | runbook T5: ONE alternation became **TWO half-arms** — `30–70` (the §D4-measured 200m half, stays) and `5.8–13.6` (the corrected half); deliberately separate so NO stale doc can satisfy a shared arm (a doc restoring 8–23 alongside tens-of-minutes/30–70 would have passed the old alternation — it now has no satisfaction token). tuning T4: same two-half restructure for BOTH docs. testlib :175 comment likewise (÷5 provenance inline). |
| runbook step-3/step-10/:486/:360 — "suspend selfHeal / resume auto-sync" machinery DELETED, replaced by the §D7 procedural don't-sync guard (0/7 gpu-ai apps carry `automated` — LIVE Application reads, D31) | runbook T5 gained four arms: (a) line-scoped BAR on `suspend|resume … auto-sync|selfHeal` INSTRUCTION-shape (correction-word exemption keeps prose that EXPLAINS the dead machinery admissible — MAJOR-1 mechanism, §12.9); (b) step-3 section must carry the don't-sync guard on `gpu-ai-llama-swap` AND the OutOfSync-through-the-window-EXPECTED sentence; (c) step-10 must state the sync IS the restore moment, and the radiance-LEAVES-NODE statement must occur BEFORE the sync/strata-back statement (first-occurrence order; tightened so the intro's "110 … scale strata back up" quote cannot masquerade as the ordering statement — honest scope: pattern-level guard, catches inverted EXPLICIT statements, not every paraphrase); (d) `selfHeal included` absence (the :486 clause fold). |
| runbook step-6 gains the §R8-Q4 capture-key receipt list | T5 step-6 SECTION arms for exactly the three tokens AC5 NAMES: `memory.peak`, `oom_kill`, `file ≈ 0`-as-O_DIRECT-falsifier. **Deliberately NOT pinned (no needle sprawl; AC5's needle sentence is the authority):** memory.events `max`-hit counting, MemAvailable ≥ 8 GiB, buddyinfo/compact_stall deltas, the 71–78 GiB pinned window, the "receipt decides never the rate" law sentence — presence of the three named keys proves the fold; their VALUES are owner-run receipts, not repo facts. |
| tuning DIO tier list → HIERARCHY wording (AC2), GOVERNOR heading → "MOST PROBABLY DID NOT PERSIST" (AC3) | **NO arm moves** — verified, not assumed: the mock-AC2 values comment satisfies every arithmetic-leg arm (all six green in a satisfiability probe); AC2's exact hierarchy wording passes the FULL tuning suite 4 ok (the DIO arms never demanded "=" framing — they pin 118.72/DEAD/xfs|ext4/3.42, all survive the reword); and the hedged heading is proven STRENGTH-BLIND both ways (unhedged tree doc 4 ok, hedged variant 4 ok — the arm tests the truth-token, never its evidential strength). Per the plan's explicit instruction: **invent NO arm here** — a strength-pinning arm would be the vocabulary class again. AC2 "=" sites (testlib :53, values :41-45): comment-wording moved to the BOUNDED-residual framing (parts 77.88 vs whole 71.04; O_DIRECT ⇒ no page-cache starvation, D30(2)/(3)) — zero assertions touched. |
| naming NON-FLIP label carried "C11 grammar fix, D27" while C12 landed grammar+figures+docs under it | :228 generalized to the class ("grammar, figures and doc waves alike"); witnesses: WAVE-A a81989b47→A, WAVE-B b1def8d1f→B, WAVE-C 698af3b78→C, landed C12 f1769df4a→NON-FLIP, synthetic C13-shape (docs + comment-only values)→NON-FLIP accept, synthetic claim-drop→refused (needs a wave shape). |

**Three-state proofs (all fresh this round):** tree-red — runbook T5 and tuning T4 RED naming the corrected half + the guard arms against the landed-8–23 docs (designed red-first, dev's wave flips them); conforming-green — rb-conf (AC1+AC4+AC5 folds) 5 ok, note-conf (AC1 figure + AC3 hedged heading) 4 ok, hierarchy-variant 4 ok; stripped-variant red — rb-stale823→envelope-half, rb-oldsuspend→(a), rb-selfhealincl→(d), rb-nocapkeys→three capture-key arms, rb-reversed10→ordering arm, note-stale823→T4. Authoring self-defects caught by the harness before handoff (third round running that the fixture-probe earns its keep): an `if` stranded at column 4 behind a comment (heredoc IndentationError), `[^.\n]` gaps that break on wrapped markdown (the C10 MAJOR-1 wrap-safety law, re-learned the hard way at line 138), and the loose `(radiance|110)…(scale|down)` ordering pattern matching the intro's either/or QUOTE instead of the ordering statement.

**§D7 guard fold — "cannot bless the old shape again", honestly:** the OLD runbook (current tree) REDS T5 on the instruction-bar (lines 361 & 690 named), the missing don't-sync guard, the missing OutOfSync-expected sentence, the missing restore-moment statement — four independent reasons; re-injecting the suspend paragraph into the conforming fixture REDS. What an arm CANNOT do: prove the absence of the WORD selfHeal (the corrected prose must be allowed to explain what was refuted — correction-word exemption, §12.9 MAJOR-1 shape), and prove sync-discipline in general — the guard arms pin the RUNNABLE/OWNER-FACING SHAPES AC4 names, nothing more.

**Laws for the §12.x list:**
- *A corrected figure moves its needle in the same wave.* A doc fix that leaves a stale pinned token behind redds the suite — the §12.10 vocabulary-vs-grammar class wearing new clothes, this time pointed at OUR OWN numbers: the 8–23 envelope was itself a vocabulary borrowing (a counterfactual line quoted as a measurement). Where a correction lands, ask what arm pins the old value; if the answer is "none", the suite just blessed the stale doc; if "some other doc", move them together (here: runbook, tuning note, values comment, testlib comment, two suites' arms — one wave).
- *Verified against a template is not verified against the cluster* (D31/D32, §D7): review r2 "verified" selfHeal from appset-charts.yaml and shipped a suspend-button guard for a policy that does not exist — 0/7 live Applications carry `automated`; the base template emits DEFAULTS the cluster-registration knob (out-of-git, RBAC-closed) overrides. Any sync-policy/annotation claim needs a live object read; and because ANY sync (manual included) re-applies git over hand-edits, the runbook's owner-facing machinery is now the procedural DON'T-SYNC guard — with the doc prose and the T5 arms pinned together, per the law above.

**Bar at this handoff (red-first, per-leg):** runbook tree T1–T4 ok + T5 RED (the table's doc-text arms); tuning tree T1–T3 ok + T4 RED (corrected-half arms); radiance **46P/0F** (testlib comment-only, assertions untouched — AC7's render-unchanged law holds: zero values lines touched by the test session); llama-swap 498P/9S/0F; amd-gpu 29P; vllm 36P; naming 5 ok bare + the six wave/NON-FLIP witnesses; tp2 3 ok (untouched); dashboards 5 ok; surface 9 ok bare + M1..M8 10 ok. Dev's wave flips: runbook T5 (AC1 fold + AC4 folds + AC5 step-6), tuning T4 (both docs' figure), nothing else — and `AMD_GPU_FLIP_COMMIT=<C13 sha>` must land the **NON-FLIP** row (docs + at most comment-only values lines).

**AMENDMENT — C13 final-r5 items 3+4 (test session, 2026-11-13, post-landing):**
(1) NEW LINK-family arm in the host-tuning suite, the §R9/D33 FICTION BAN:
a line in the LINK section naming a retimer/re-driver/dock-switch with no
same-line DENY word REDS, naming the §R9 facts in the message (the DEG1 is a
PASSIVE Gen4-x4 dock — no switch, no retimer, not hot-plug-capable — and
c2:00.0/c3:00.0 are the R9700's OWN integrated Navi bridges 1002:1478/1479,
so exactly ONE link negotiates root-port→card); corrective sentences that
name the components only to DENY them stay GREEN via the exemption — the same
instruction-vs-explanation line §12.9 drew for the selfHeal and `--check`
bars. Teeth: the REAL main-merged pre-fold copy (`git show
f1769df4a:.agents/notes/radiance-host-tuning.md` → RAD_TUNING) REDS naming
line 28 with the shipped `…cable or the retimer…` sentence, and a synthetic
"Set the retimer EQ… or try the dock's switch" REDS; the branch doc (folded
by bf950d22a) runs 4 ok. (2) The sensitivity law this §12.13 owes verbatim:
**the guard arms are LINE-SCOPED and therefore SENSITIVITY-BOUNDED — an
instruction that shares its line with a correction word can PASS (r1's
rb-sneak2 probe: GREEN), and a correction that wraps to the next line can
FALSE-FIRE (r1's rb-explanatory probe: RED) — they are tripwires, not proofs,
and both failure directions are accepted by design rather than patched with
multi-line windows that would widen the sneak surface; authors keep the
correction token ON the instruction line (r1's rb-explanatory2: GREEN). The
same line-adjacency law governs the OWNER-EXECUTED marker (FRICTION,
2026-11-13 C13 r1-fold): a mid-paragraph clause insert re-wrapped the setpci
command away from its marker and T3 reddened semantically-fine prose —
repair by PROSE RE-ARRANGEMENT (move the marker with its command line), NEVER
by loosening the arm.** And the fiction class itself stays upstream of every
arm: a token-presence test can never catch advising a component that does not
exist (bf950d22a's FRICTION law) — this arm bounds the advice SHAPE, humans
bound the facts. No behavior of any existing arm changed; nothing loosened.

### 12.14 C14 test round — VERIFY-FIRST arm check for the docs-only rewrite (test session, 2026-11-14; wave 11, §D10/§R10/D34/D35/D36)

The round exists to make a docs rewrite unable to silently disarm the suite: the
arms were walked against AC1–AC3's INSTRUCTED prose BEFORE dev's round (the C13
lesson inverted — there dev's line-shape misses fired T3/T4 mid-authoring; here
the arm moves deliberately, up front, and the suite must be green BOTH before
(the current, pre-rewrite note) and after (the truthful fixture). Law recorded:
**a docs rewrite must be arm-checked BEFORE the dev round, not repaired after it.**

**Arm-survival table (at-risk → decision):**

| planned prose (C14 AC) | arm that reads it | decision → what dev MUST land |
|---|---|---|
| §1 ladder rewrite (rungs 0–4, witness law, census 49→50→48) | T2 LINK: `TargetSpeed` presence; `REPRINTED\|proven downgraded` presence; open-clause guard on retrain-vs-luck | UNMOVED — AC1 instructs the tokens (D34's `LnkCtl2 Target Link Speed: 16GT/s` row lands TargetSpeed; rung-0's re-printed-chain row lands REPRINTED; every rung says CLOSED/falsified) |
| dock-bypass / active-dock hardware language | T2 fiction-ban (trigger: `retimer\|re-?driver` + dock-qualified `switch`; DENY list: no/not/none/passive/retired/moot/without/integrated/1002:147x/navi/does-not-exist/no-longer — LINE-scoped) | UNMOVED, satisfiability PROVEN on the exact instructed sentences ("no retimer, no switch", "the purchase of hardware the DEG1 is NOT, for it has neither"); re-advertisement synthesis REDS |
| NOT-fixes rows (`pcie_aspm=off`, `setpci` overrides) | NEW (this round): per-line NOT-FIX denial guard — every `pcie_aspm` line must carry `NOT-FIX\|no change to PCIe link speed\|stabilit…`, every `setpci` line `OWNER\|NOT-FIX\|nothing to write\|zero\|stop\|retrain` | ADDABLE discipline, silent on today's note (no tokens yet) — dev's rows carry both quotes verbatim ("no change to PCIe link speed" R10-S9; "nothing to write" D34) |
| `d3cold_allowed=0` + `amdgpu.runpm=0` STABILITY sub-block | NEW: section-WINDOW re-brand guard — a param↔speed pairing within 90 chars (WRAP-ALLOWING `[\s\S]`) must have a deny word in ±220; stability label (stabilit/hygiene/`device lost from bus`/BOCO) must exist in the section when d3cold/runpm appear | ADDABLE — first draft was line-scoped and MISSED the wrapped synthesis re-brand ("…runpm=0 boot param — pin these two and the link retrains⏎Gen4…"); fixed at authoring, synthesis now REDS. §R10-Q4 is the encoded law: anything that does not land LnkSta first is not a fix |
| udev-rule + setpci write mechanics | T3 HOST_WRITE (echo/tee→/etc, setpci, …) + OWNER marker | MOVED: **test-side defect fixed pre-dev** — the OWNER regex `owner[- ]executed\|owner lane` did NOT match the instructed "OWNER-lane" (hyphen) — widened to `owner[- ](?:executed\|lane)`. The adjacency law is NOT loosened: the marker must stay same-or-previous LINE (my own first fixture draft wrapped it away and T3 correctly reddened — repair prose, never the arm: FRICTION's C13 r1 law, re-witnessed) |
| §14 exit-banner rewrite | audited: NO current arm pinned "0 dispatches" or the 154 figure (only the family HEADING token) — **verified-nil**; and the new truth cannot be armed unconditionally without REDDING the PRE-rewrite tree (green-both-ways law) | ONE-WAY arm ADDED: if `20678` appears, the banner must be quoted COMPLETELY (13736/71.40/36%/300/67.2) AND carry the adjudication word (`read artifact\|supersed`). Truncation synthesis REDS ×2. The idle-claim regression surface ("the mover is IDLE" re-advertised without the banner) stays HUMAN-armed territory until dev lands — record honestly; a post-landing touch can pin the §D10.5 story fully |
| new cites §R10 / R10-Qn / R10-Sn / R9-Sn / §D10 / D33–D36 | T1 resolver | EXTENDED (never deleted): `§R<n>`→`^## §?R`, `R<n>-Q<m>`→`^### R-Q` heading, `R<n>-S<m>`→`^\| R-S \|` source row (verified both §R9 and §R10 number sources that way, incl. R9-S17); fixture-probe cites the whole new set conforming (GREEN) and the fake set (§R11, R10-Q99, R10-S99) REDS; a real-doc synthesis with fake cites REDS T1 |
| frozen set (AC4) | headings×15 order, envelope pair halves, sums 110/71.04/118.72/115.28/9.80/38.96, T4 coherence, runbook untouched | UNTOUCHED — verified: truthful fixture runs 4 ok INCLUDING T4, current note 4 ok |

**Green-both-ways proofs:** CURRENT note 4 ok · TRUTHFUL fixture (the full AC1/
AC2/AC3 rewrite, written as dev's checklist demo) 4 ok · fiction→T2 RED ·
wrapped-re-brand→T2 RED · aspm+setpci cures→T2 RED (and the setpci line T3 too)
· stale cites→T1 RED · banner-truncation→T2 RED · mover-idle regression→GREEN
(the named gap above). Two self-defects caught by the synthesis set BEFORE
handoff: the line-scoped re-brand window (miss direction) and the escaped-dot
substring tokens (`"71\.40"` as a LITERAL — a false-red waiting to blame dev's
correct prose); the third find was the genuine test-side exemption gap
("OWNER-lane"). Authoring lesson extension: conditional arms must be
synthesized in BOTH directions — an arm that cannot red the lie AND green the
truth is half a tripwire.

**LAW (§12.x list):** *verify-first for docs rounds — when the deliverable is a
prose rewrite, the test session walks every instructed sentence through every
armed shape BEFORE the wave: satisfiability is proven on the exact prose the
plan tells dev to write, discipline arms are added in the same wave, and the
suite is green on the old note and the new fixture both. A rewrite discovered
to disarm arms in the dev round is the §12.10 class re-timed: the arms were
vocabulary about the OLD document.*

**Footnote (aislop local-pin, this round):** aislop@0.21.0 reached the registry
during the C14 window and `npx --no-install aislop` (the repo's standing
command, latest-matches-cache since C12) began refusing outright — npx resolves
the DIST-TAG before consulting the _npx cache. Workaround used and available
to review: invoke the cached binary directly
(`node ~/.npm/_npx/<hash>/node_modules/aislop/dist/cli.js ci --changes`, 0.20.1)
— same engine, same verdict (100/0/0). Coord may want a repo-visible pin
(package.json devDependency or a documented hash path) so the gate command
stops floating; recorded here because every agent session runs this bar.

### 12.15 C15 test round — the q27 lane: third-peer re-pin wave + the new legs (test session, 2026-11-15; wave 12, D54/D56, §R19, §D54)

Owner extension consumed, not re-litigated: a SECOND radiance release
(`radiance-q27`) via the roster `chart:` override on the ONE existing chart
dir — `charts/radiance/values.yaml` is a ZERO-DIFF file by design (D56(1)),
so the q27 truth lives in the `radiance-q27:` service overlay subtree
(whole-list replacement) and its test legs read THAT subtree plus a
same-chart render under release name `gpu-ai-radiance-q27`. Red-first:
16 arms RED today naming C15 (the §D54 probe's promise is a leg, not an
excuse); the fn witnesses all stay green (the bar below is verbatim).

**Re-pin wave (T2 enumeration + one recorded catch):**

| arm | re-pin | today |
|---|---|---|
| `test_config_parity._assert_strata_peers` | wave law moves to the FINAL state: `wave == {strata, radiance, radiance-q27}` (strict — C15 ships peer+golden+roster in ONE commit, no interim survives a boundary; the vllm/third-phantom-is-drift wording survives in the message) + the q27 evidence-conformance arm (proxy/timeouts/floor 4/models vs ITS OWN file) | RED (gpu-ai) |
| `test_radiance_peer.test_t3_golden_three_peer_shape` (renamed) | golden peers keys `{strata, radiance}` EXACT → three-key set + golden-q27-block-vs-evidence; **the re-capture itself is C15-DEV's paired obligation (D8, §12 golden law) — this session authored NO golden from values that don't exist**; the message names C15-dev as the owner | RED |
| `test_catalog_contract.test_c05_no_phantom_catalog_entries` | phantom allowlist = peers.radiance.models (render-read, fn property byte-kept) ∪ the q27 wire list, with `q27_rendered == q27_ev.models_allowed` pinned (else the fn leg's auto-emptying property is silently weakened; the conformance IS the C15 red) | RED |
| `charts/radiance/tests/test_peers_stability.py` (the §D54-F :32-66 file — lives in the radiance suite, not llama-swap's: the launch's directory attribution is a slip) | per-peer extension: q27 evidence ↔ Q27 constants ↔ q27-render served id (one id authority; proxy law release-independent) | RED |
| `test_coexistence_wiring` | scalars-only leg STAYS SCOPED to the fn `radiance` subtree (the q27 block is list-replacement BY DESIGN — the anchor trap makes scalars useless there; D56(1) — the new leg's docstring records the carve-out); ADD: q27 ingress skip-comment (RED today, greens at D4) + q27-id-out-of-outer-matrix clone (green drift bar); custom-values ban UNMOVED (its "radiance" substring already covers any q27 key — not widened, no key ships) | 1 RED / 1 green-drift |
| `test_strata_wiring` :177 + `test_flashnext_blast_radius._cf77_peers_carved` :212 | the C04 precedent's SAME-WAVE duty (§12: "anything that hardcodes peers-map equality gets the wave carve") — the sanctioned wave grows the q27 state and the carve/leg pins it to evidence; **§D54-F's enumeration MISSED these two** (the §12.3 class law caught them: dev's landing would have false-redd them) | green both ways |
| `tests/pipeline-models/surface.sh` M8 | A: TWO trios HOLD (fn loop byte-verbatim; q27 loop pins 8/4/0 + shared modelID + ctx 200000 + [text,image]; the strict-below-fn relation is the exact-value arithmetic — priority-0 semantics UNVERIFIED, arms pin the AUTHORED value, C16's smoke is the receipt); **A2 RE-FROZEN: base gains fn's trio → added == q27 trio EXACTLY** (the recorded test-lane choice; rejected: a per-wave multi-delta law); C15 serving-fact clone (peers.radiance-q27 == its evidence, floor 4, no /v1); D: negative needle cloned per q27 wire id; E: favorited-table q27-row needle (source AND mirror — D6 + the rulesync twin); bare M1..M7 UNTOUCHED | M8 RED; bare 9 ok |
| `charts/radiance/tests/test_q27_lane.py` (NEW; 21 legs after the r2 re-pin) + `radiance_testlib.py` Q27 constant block | roster entry EXACT {namespace, ServerSideApply:"false", chart: radiance}; render legs (replicas 0, args set-equality, absence set, 24Gi pair + INHERITED cpu/claim, init four-literals + C11 grammar at the SECOND call site + rejected D27 forms, kinds ban, name dedup, sentinel-free); AC8 comment legs (DOWN-first, resting fn 1 / q27 0, D31/D32 + OutOfSync-expected, the **502 idle-law interlock** — re-pinned at r2 from the unsourced 503, fixture-self-proven both ways, — no-key ruling) + the r2 additions: `test_c15_q27_headroom_arithmetic_commented` (125.08/9.80 from the overlay region — the arm that CONSUMES the formerly-dead `Q27_HEADROOM_GIB`, §12.16 addendum), `test_c15_q27_subtree_model_path_matches_the_args` (enforcement parity: the render-inert decorative copy must equal the args literal — three-place keep-in-step), `test_c15_503_swept_from_the_idle_law_carriers` (grep-class ban over services/.opencode/.rulesync, the AC4 idiom); pack-ledger verbatim at the new home; AC4 keyless `git grep` (the env token is ASSEMBLED in-test — the ban scopes `tests/` too, so no source file may spell it); CI: q27 extraction needle (RED until D7) + both-wave-state execution (green). `test_contract.py:113-120` path-set pin needs NO re-pin (D7 adds STEPS not paths — the leg walks runs only; recorded test-lane call) | at the r2 test round: 19 green / 2 designed-red naming C15-r2 (AC8 idle-law carrier re-word, 503 sweep purge); at the C15 handoff it was 14 RED / 3 green-drift |
| `evidence/radiance-q27-peers-expected.yaml` (NEW) | per-key D13 sibling, test-authored, dev-must-not-edit header, models_states seeded [qwen3.8-27b-radiance], floor 4, keyless, the 502 idle-law note (r2 — the first edition's 503 comment repeated the coord parenthetical; corrected test-side, dev cannot edit evidence), OQ-16 honesty comment | fixture |

**HOLD-green across the wave (witnesses, UNMOVED):** the 46 fn radiance legs,
`radiance-runbook.sh` T2 one-block law (the q27 boot docs ride C16 with
their OWN contract script — folding a q27 args block into the fn runbook
would red or weaken it, §D54-F), `radiance-host-tuning.sh` (IMMUTABLE,
run-only), §12.14 frozen sums `110/71.04/118.72/115.28/9.80/38.96`
(q27 touches none of fn's numbers), the strata surfaces (Q5), golden/gpu.*
hygiene, M1..M7, vllm 36 + amd-gpu 29 + naming 5.

### 12.16 C16 test round — the q27 boot-note contract + the tp2 re-pin (test session, 2026-11-15; wave 13, §12.14 verify-first applies)

NEW `tests/notes/radiance-q27-boot.sh` (T1-T5, the runbook's contract idiom
pointed at `.agents/notes/radiance-q27-boot.md`): **designed-red naming C16**
— the note does not exist yet (the chunk's split reason: the note's single
fenced args block must equal the LANDED C15 subtree, a real dependency).
T1 existence + steps 0-7 + posture + OWNER-EXECUTED command law + the §R19
citation resolver EXTENDED (generic `§R<n>` / `R<n>-Q<m>` / `R<n>-S<m>` /
`R19-A..F` receipt rows resolve against RESEARCH.md — never dodge citations
by dropping them, the AC4-C14 precedent; the note MUST cite §R19 at least
once); T2 EXACTLY ONE fenced args block, multiset-equal to the landed
`radiance-q27:` subtree args (parse-compare vs the render source, never a
re-typed copy; any second args block reds); T3 marker law (same-or-previous
line, C13 r1: repair by prose re-arrangement, never by loosening the arm) +
the fn-DOWN-first/q27-UP-second order on the RAW text (the self-test caught
a join-lines window-leak defect at authoring — the §12.14 fixture habit
applied to our own arms); T4 attribution (122 → model-card/TP1/single-stream
with the prose-77/mixed co-window; 116 → Wilde/third-party + n=4/64K/Gen4;
280 → 4-stream-total; the no-fn-speed arm reds any Flash-Next radiance
tok/s figure absent a negation word) — **synthesis-proven GREEN-BOTH-WAYS
inside the leg**: the truthful attributed row PASSES and the bare-122 +
fn-figure fixtures FAIL the validator at every run (exit 2 on self-defect —
a half tripwire is LOUDER than a missing note); T5 the ban legs (no
`--api-key` in ANY fenced command; the env token appears only in
dropped-marked prose — the token is assembled at runtime, the AC4 ban
scopes tests/; no `/v1` on printed proxy URLs; the don't-sync law names
BOTH `gpu-ai-radiance-q27` and `gpu-ai-llama-swap`; the 502 idle-law
interlock — 502 / peer proxy error / no endpoints / loud / never silent,
with a 503-purge ban (r2 re-pin, see addendum);
the reversed-order fixture REDS — self-proven). Verified at handoff against
a conforming fixture set via the documented env overrides (§12.5 law):
truthful note + landed-subtree fixture ⇒ 5 ok; second args block ⇒ T2 RED;
bare 122 ⇒ T4 RED; fenced keyed rider ⇒ T5 RED; published fn figure ⇒
T4 RED. Re-pin of `radiance-tp2.sh` (C16 T2): the T2 resolver gains the
same generic-round extension (the SHIPPED annotation cites §R19 — silently
inert cites are the AC4-C14 class); T3 gains the §9/§11 arms — the §9
ruling sentence + the sketch's `radiance-tp2` token SURVIVE D2's annotation
(rewrite-in-place reds), and a dated `SHIPPED (cf-143 C15` note must carry
the resolved-plumbing set (radiance-q27 naming, roster `chart:` override,
per-key evidence, pod-swap-at-replicas-0 shape, the still-locked card-2/
AD-144 + RE-VERIFICATION limit) — **ONE-WAY/green-both-ways by necessity**:
C15's own AC10 demands tp2.sh 3 ok BEFORE dev D2 lands, and the truthful
fixture + the truncated + rewrite fixtures prove the arms bite (both
directions at handoff; current doc stays 3 ok). §12.14 frozen sums and the
tuning suite: untouched. No new NEEDS_INFO: no frozen sum moved — q27's
9.80 arming reads the OVERLAY region, the fn comment's §12.14 needles stay
byte-verbatim.

**C15-review-round addendum (same test lane, coordinator-authorised):** the
`amd-gpu-naming.sh` n2 NON-FLIP class was the wave's one faulty validation —
D56's topology is contractually carrier-touching (service roster/overlay/
peers) and claim-neutral (claims chart-INHERITED, `charts/radiance`
ZERO-DIFF), so the `touches_carrier` file-name proxy made every accepted
shape unreachable while the census itself certified the commit (dev's dev-tree
census: `services/gpu-ai/prod/values.yaml 2→2`, five files `0→0`; my re-run
confirmed). REPAIR: the census now runs FIRST for the class (the C11 note's
"census keeps the teeth" reading) as a per-file **sorted multiset of claim
lines** (indent+name+value byte-equal), not a count — the file-name proxy is
dropped and the rename hole it accidentally guarded (same-file
`gpu-8060s→gpu-9999z` is count-neutral 2→2) closes stronger than before.
Teeth re-proven four ways at this commit: bogus sha ⇒ "not a commit";
planted added-claim wave (all standalone needles pass) ⇒ same-wave
violation FAIL; planted renamed-pair wave ⇒ FAIL (COUNT equal, multiset
differs — the old census would have blessed it); dev's real q27 commit
(`git stash create`) ⇒ NON-FLIP ok; historical WAVE-C 56142d511 still
verifies with its transfer checks; my own 8308a3719 still NON-FLIP; bare
run 5 ok. Mechanical completion, not a loosening: no claim-moving wave gains
a path it lacked (shapes checked first, multiset ⊆ count-equality as a
rejector), and carrier waves can only pass by being provably neutral.
**Recorded honestly:** the DROPPED `touches_carrier` proxy never listed
`charts/radiance/values.yaml` at all, so the old guard also blessed a
standalone radiance claim-line wave (rename the pool in the radiance chart
with no service file, no runbook, no partner — carrier law is exactly what
that is); the census-first repair closes THAT hole too, not merely the D56
reachability gap.

**C15-review-r2 same-wave arm change — the 502 re-pin (test lane, cause
named):** the AC8 "503-while-idle honesty" arm (test_q27_lane.py), the
boot-note validator's same arm (radiance-q27-boot.sh T5) and the q27 peer
evidence header all repeated an unsourced **503** that originated as the
launch prompt's parenthetical and propagated into the plan as if evidence —
the D54(4)/§R19-Q4 discipline ("no number without its condition") applies
to status codes exactly as to tok/s figures. Reviewer-sourced truth (llama-
swap proxy/peerproxy.go + internal/router/peer.go, docs/PR #619): network
errors surface as a structured **502 peer proxy error**, and a replicas-0
Service has NO endpoints, so the dial fails at transport — llama-swap
neither health-checks nor hides peers, so `/v1/models` still advertises the
idle lane. "Loud, never silent" SURVIVES; 503 does not. All three carriers
re-pointed to the canonical sentence's FIVE interlock tokens (502 / peer
proxy error / no endpoints / loud / never silent) as a vocabulary contract
with dev's r2; new arms: `_idle_law_missing` fixture-self-proven both ways
(canonical PASS, bare-503 and token-dropping carriers RED on every run),
`test_c15_503_swept_from_the_idle_law_carriers` (grep-style class ban, the
AC4 idiom, over services/.opencode/.rulesync — word-boundary, so port 5030
and gnetId 15038 are naturally clean), and the two enforcement-parity closes
(item 3: `Q27_HEADROOM_GIB` now consumed by the overlay-comment arm; item 4:
the render-inert q27 `modelPath` copy armed against the args literal with
the three-place keep-in-step law). The AC8 arm is DESIGNED-RED naming
C15-r2 until dev re-words the carriers — and `AMD_GPU_FLIP_COMMIT=<r2 sha>`
must stay NON-FLIP: comment-only rewording moves no claim line (proven
against 801e66693 itself, a carrier-only claim-neutral wave).

## 13. 2026-11-feat-radiance-multi-instance — the whole-ticket test wave (test session, 2026-11-22)

One session authored the suites for C01–C06 before any dev ran, so every chunk
has a designed-red contract naming it. The pipeline-models axis of the same wave
(the catalog ctx pair, D20 routing, the four-trio ladder, the M8-F flip, the
M8-H runner-literal pairing, the new M9 fleet arm) is recorded in
`tests/pipeline-models/TEST_SPEC.md` §1–§6 and is not repeated here.

**C01 — pool rename `"gpu-r9700" + "-1"` (assembled, per the needle law) →
`gpu-r9700` (owner ruling D21).** The name
space is now three tiers: HISTORICAL (`gpu-ai-pro-` + product, what the marketing
string sanitizes to — the derivation witness), RETIRED (this ticket's victim),
LIVE (`gpu-r9700`). Every test-side literal of the retired tier is **assembled**
(`"gpu-r9700" + "-1"` in python, `"amd.com/gpu-r9700"-"1"` in bash): a test file
spelling a retired pool is the residue the zero-stale sweep exists to find, and
this wave made that sweep real (`charts/amd-gpu/tests/test_provenance.py`
third-tier legs, `tests/services/amd-gpu-naming.sh` `retired_hits`). The bash
constant blocks moved to the live name **in the test wave** (they are needles, and
a needle cannot carry a name its own sweep bans); the python constants block
(`amd_gpu_testlib.py`) stays dev's C01 edit site and `test_r9700_rename_ruling_strings`
reds until it moves, including the new assembled `RETIRED_R9700_POOL_NAME`.
The two C01 findings the wave produced: **n3 was vacuous** — its bare-value claim
pattern matched none of the shipped `: "1"`/`: "2"` pairs, so the carrier law it
advertised had never run; sharpening it immediately surfaced the cf-144 q27
overlay pin as an un-listed sanctioned home, now admitted with a structural
guard (a service-file claim must sit in a `radiance*` release's
`containers/*/resources/{requests,limits}`). Same defect found and fixed in
`test_cf143_naming_flip.py::_live_claim_lines`. And `test_zero_stale_*` lists the
full C01 work set (13 files) in its failure text — that list IS the wave's
checklist.

**C03 — generic shell.** The equivalence legs are fixtures, not prose memory:
`charts/radiance/tests/capture_c03_fixtures.py` stores each existing release's
rendered Deployment with the pool name folded to `<POOL>`, and
`test_c03_generic_shell.py` compares the post-move render after the same fold.
The fold is what lets a pre-C01 fixture bless a post-C01 render while still
redding a retired-pool straggler (it folds to `<POOL>-1` and matches nothing).
Designed-red: the chart still ships lane args/claims/pack literals, and NOTES.txt
is still the fn lane's private page. **Plan-vs-tree correction:** gotcha 11's
"the q27 overlay's inert `radianceFetch.sourceDir`" is not present at this
ticket's base (the cf-144 wave removed it) — the live defect is the whole-`command`
script replacement, which C03 retires; the sourceDir leg therefore ships as a
bar, not a red.

**C04 — strata's real claim (D17, mechanism b1).** New suite
`charts/llama-swap/tests/test_c04_strata_claim.py`, every claim-shape leg through
`project_valuesobject` (D26): the claim pair + the 110Gi survivor + the same-wave
`replicas: 0` park are red naming C04; the b1 KEEP-list (privileged, `/dev/kfd`,
`/dev/dri`, the rocr carriers) and the chart/gpu-cluster claim-less shield are the
green drift bars. A leg demanding strata lose hostPath/privileged is a FAULTY
TEST under b1 (R-Q5: the patched plugin mounts no `/dev/dri`) — route to the test
session, never comply in code. The UUID arm stays gated on the owner's R1 paste:
`test_c04_no_blind_uuid_pin_without_the_r1_receipt` passes on the ordinal posture
and reddens if UUID tokens ship with no recorded receipt (R-Q2 silent truncation).

**C05 — four-lane roster.** Lane specs (served ids, memory, claim counts, floors,
priority classes, pack identities, transcription sources) live in
`radiance_testlib.LANES`; the numbers themselves are decided in
`tests/pipeline-models/TEST_SPEC.md` §3 and the evidence YAMLs.
`charts/radiance/tests/test_resting_lanes.py` holds 23 legs: roster shape,
resting replicas, the Guaranteed pair on the renamed pool, the two transcription
proofs (flash-TP1 against `e7536b2c9^:charts/radiance/values.yaml` with only the
served id swapped; 27b-TP2 against the sibling q27 block plus `--tp 2 --tp-wire
wht6`), internal-only renders, pack-skip and idle/scale comment laws, peers
parity against the test-owned evidence, the outer models/matrix bars, the
claim-math arithmetic (which counts strata), and the CI step legs.

**C06 — the roster note.** New suite `tests/notes/radiance-roster.sh` (T1–T4).
T2 is the interesting shape: it re-derives every claimant's claim count, replicas
and served id from `services/gpu-ai/prod/values.yaml` and requires the note's
table row to agree — prose memory is not evidence — and T4 falsifies a row to
prove T2 can fail. Designed-red until the note ships.

### 13.1 Run matrix for the wave

| Surface | Command | Posture at handoff |
|---|---|---|
| amd-gpu | `python3 -m pytest charts/amd-gpu/tests -q` | 3 designed reds (constants, marketing-identity annotation, retired-tier zero-stale) |
| radiance | `python3 -m pytest charts/radiance/tests -q` | C03 chart-shell + NOTES reds; C05 `test_resting_lanes.py` 20 reds; the rest green |
| llama-swap | `python3 -m pytest charts/llama-swap/tests -q` | `test_c04_strata_claim.py` 5 reds; `test_cf143_naming_flip.py` green on the re-pinned law |
| carrier sweep | `bash tests/services/amd-gpu-naming.sh` | n3 red on the zero-stale list (n1/n2/n4/n5 green) |
| notes | `bash tests/notes/radiance-{runbook,tp2,q27-boot,roster}.sh` | runbook + tp2 red on the pool-name needle (C01's notes sweep), roster red on T1 (note missing), q27-boot green |

`export PATH=$HOME/.local/bin:$PATH` first (helm lives in `~/.local/bin`; without
it the helm-guarded legs skip silently), and `helm dependency update` the four
charts that vendor the app-template. Fail-fast bash suites print only the first
red — run arms individually to enumerate them.

### 13.2 C05 landing round — the M8-A2 re-freeze, the five-peer enumeration wave, the golden re-capture (test session, 2026-11-22)

The C05 dev round landed the two resting lanes (radiance-flash-tp1,
radiance-q27-tp2: full trios + peers entries + catalog rows, D19/D28/D45);
this round lands the test surface against that tree. Three duties, per §9.

**Golden re-capture (the paired obligation).** `golden/gpu-ai.config.yaml`
re-captured per §1 from the C05 tree. DELTA, annotations excluded: exactly
**+20 / −0 lines, pure growth, all inside `peers`** — the two new blocks
`radiance-flash-tp1` (floor 3, id `qwen3.8-flash-next-radiance-tp1`) and
`radiance-q27-tp2` (floor 2, id `qwen3.8-27b-radiance-tp2`), each proxy
`…:8000` NO `/v1`, timeouts 30/1800. Mandated by D19; floors are each lane's
OWN default class (D28/D45), block bytes deep-equal to each lane's own peers
evidence file (D13). models/matrix/macros/hooks/scalars byte-untouched — the
capture script verified old-content-is-a-subsequence (no replace/delete opcode
span) BEFORE writing, and the structural arms were green pre-capture (§8.3
cadence). The dated capture note is the golden's first annotation block.
`evidence/flashnext-pre-chunk-baseline/` is deliberately NOT re-captured:
it pins the pre-C01 era (the baseline IS the era witness); its carve legs
were extended, not refreshed.

**Enumeration pins — the five-key wave everywhere.** The sanctioned peers
set is now `{strata, radiance, radiance-q27, radiance-flash-tp1,
radiance-q27-tp2}`; re-pinned at all four pinned sites:
`_assert_strata_peers` (test_config_parity), the strata_wiring wave tuple,
the blast-radius `_cf77_peers_carved` carve, and `test_t3_golden_three_peer_shape`
(name kept as era label; body is the five-peer law). Each site ALSO grew a
per-lane evidence arm for the two resting lanes (the fn/q27 arms' precedent):
the carve excludes the whole peers subtree from the blast-radius diff loop,
so a mutated resting peer would otherwise ride the carve in silently — each
lane's block must now deep-equal its OWN evidence file at every pinned site.
The two new lanes share one parameterized loader/builder pair in
`llama_swap_testlib` (`radiance_lane_peers_evidence` /
`expected_radiance_lane_peer` keyed by lane) rather than two more
twin-parser clones; the fn/q27 loaders stay as era pins. The phantom-catalog
allowlist grew by exactly the two resting routed ids — evidence-backed
exceptions only (the lane renders + its evidence file exists), never an
allowlist-of-everything.

**[2026-11-24 fp8v4-lane C01 dated widening — annotation only, no re-capture].**
The sanctioned peers set grows to SIX at `{strata, radiance, radiance-q27,
radiance-flash-tp1, radiance-q27-tp2, radiance-q27-fp8v4}` and the same four
pinned sites re-pin to it (`_assert_strata_peers`, the strata_wiring wave
tuple, the blast-radius `_cf77_peers_carved` carve, `test_t3_golden_three_peer_shape`),
plus a third resting lane in the parameterized loader (`RESTING_RADIANCE_LANES`
now carries radiance-q27-fp8v4, its evidence file
`radiance-q27-fp8v4-peers-expected.yaml`). `golden/gpu-ai.config.yaml` is NOT
re-captured in this wave — the six-peer golden is C03's paired obligation (the
test landing round re-captures against C03's RENDER once the fp8_v4 block lands,
§8.3 cadence); here the five-vs-six delta stands as the designed red naming C03.
The peer floor for the new hop is its OWN default class, 1 (D-22, floors
5/4/3/2/1), never a borrowed fn-5/q27-4; the evidence YAML and M9-C carry it.

**[2026-11-30 cf-161 C03 re-freeze — annotation, supersedes the sixth-key
identity above].** The sixth sanctioned key is now `radiance-q27-i4r` (the
rebased fifth lane, gpu-homed): U-6's unmerged fp8v4 special cases — the
un-homed render skip in `test_catalog_contract`, the deferred-hop note, and
the fp8v4 evidence file (deleted) — are retired, and the exempt surface for
the gpu-ai-radiance host sweep dies with them. The six-key wave shape, the
three-pinned-site set, and the floor 5/4/3/2/1 arithmetic carry across
byte-equivalent; the dtype id inside the key does not (the retired tokens are
barred from live surfaces by cf-161 AC3).

**M8-A2 re-freeze (pipeline-models axis).** The frozen catalog delta is now
the 86-key base + fn trio + q27 trio + the two new trios, minus the retired
vllm trio — verbatim-aligned with M9-B's base (one formulation, not three).
The planted-seventh arm (a catalog key outside the frozen delta reddens M8)
was re-verified against the live jsonc with the negative control, and the
`limit.context` fail-message now names both figures (served 200000 vs the
owner's trained 262144, D27). The ctx verdict itself is an OWNER finding
reported by this round, not applied here.

**Addendum, same day (post-D47).** The owner ruled D47: the six new rows flip to
262144 (family convention; the reviewer's dissent — 200000 equals served
admission, so no truncation class exists there, and the risk runs the other way
— is recorded in the ticket's FRICTION). The flip landed with zero test-leg
movement, exactly as D47 predicted, because no leg read the new rows' ctx — the
unpinned-convention class D27 keeps teaching. The follow-up test round grew the
M9-A2 ctx legs (per-row figure + both-figures prose, planted-drift teeth on both
halves); the current law lives in `tests/pipeline-models/TEST_SPEC.md` §1, not
in this dated note.

### 13.3 cf-161 C04 landing round — the EIGHT-key wave, the floor byte, the C04 re-freeze (test session, 2026-12-01)

The C04 dev round lands `radiance-long-context` (four authored differences:
kv `i4r`, ctx 524288, rope `yarn:2`, own served id) plus the ROUTING half:
both flash trios (i4r 4/0/0, long-context 3/0/0, D18 swap) and the sanctioned
`radiance-i4r` peer-floor flip 1 → 0. Test-side duties, this commit:

**Golden, SURGICAL again (the paired obligation, C03 precedent carried).** The
§1 render was taken; the peers diff came out exactly the sanctioned pair — +1
block (`radiance-long-context`, floor 0, id `qwen3.8-flash-next-radiance-
long-context`) and the i4r hop's `priority?` byte 1 → 0 — with every other
peers block byte-identical, while the NON-peers sections carried unrelated
model-roster drift (the same reason C03 chose the surgical route). So the
landing move is the two surgical peers-block edits of the RENDERED bytes, not
a full re-capture: the golden carries only the wave (chunks/C03.md/C04.md
"the golden carries only the new hop"). `test_t3_golden_relocation_shapes`
re-pins to the EIGHT-key capture (seven radiance + strata) and the per-lane
evidence-shape loop grows to four resting lanes; `RESTING_RADIANCE_LANES`
grows to FIVE.

**Floor pair.** `evidence/radiance-i4r-peers-expected.yaml` flips 1 → 0 in
the same commit as the values hop (the sole evidence-file edit of the run —
the pair law `test_c03_i4r_peer_floor_tracks_its_routed_state` executes;
rows, hop and evidence agree at every commit or the leg reddens).

**M8-A2/M9-B re-freeze (pipeline-models axis).** The base advances past the
C05 six AND the C04 six (twelve trio rows appended — the `I4R_C03_BASE_KEYS`
era line in §13.2 is superseded by `C04_REWORK_BASE_KEYS`); `wantAdded` is
now EMPTY and `wantRemoved` stays the vllm trio; the planted-seventh arm
still refuses any extra row (re-armed: the equality has no growth lane).
Radiance census fifteen → twenty-one.

**Ctx goes PER ROW.** `CTX_FIGURE` stays the family default 262144;
`CTX_BY_ROW` names ONLY the three long-context rows at 524288 — the family's
first ctx divergence (D18: the doubled window reached by rope-scaling yarn:2;
G1). Three teeth self-prove: planted 200000 on a family row, planted COLLAPSE
of a depth row to the family figure, and the stripped-prose control.

**Tie closure + the named amendment.** `ACCEPTED_LOW_TIES` closes the
zero-low set pairwise — SEVEN pairs (the low-1 fn↔27b-tp2 pair + C(4,2) over
q27, q27-i4r, radiance-i4r, radiance-long-context), full catalog ids, and
`lowTieErrors` became truly pairwise (the old first-seen map could not see
five of the six zero-low pairs). The within-lane law gains the NAMED
no-cheap-queue exception naming BOTH flash lanes at EXACTLY urgent > default
== low == 0; a planted THIRD non-strict trio reddens. Ladder messages re-pin
to "five strict trios + two named no-cheap-queue trios". M9-C carries all
SEVEN floors (5/4/3/2/1 + the two named 0s).

### 13.4 cf-178 C03 fix round 2 — `peers.radiance` retired, the honest-id duty moves, cross-peer uniqueness gets an arm (test session, 2026-12-07)

**The topology fact (owner ruling D35, from the D32 review blocker).** The pinned
router build (`ghcr.io/mostlygeek/llama-swap unified-vulkan-266`,
`internal/router/peer.go:177-185`) grants a bare model id advertised by more than
one peer NO unqualified route, and `ValidatePeerNamespace` does not reject the
pair because the two fully-qualified names differ: the config validates, the
ArgoCD sync succeeds, the request fails. The cf-178 ruling-4 hop
(`peers.radiance` → `gpu-radiance-long-context`, advertising the same id as
`peers.radiance-long-context`) was exactly that shape, so the owner retired the
`radiance` peer key. Present law, enforced everywhere below:

- `peers.radiance` is ABSENT from every render and every golden.
- `qwen3.8-flash-next-radiance-long-context` has EXACTLY ONE provider peer
  (`radiance-long-context`), floor 0, timeouts 1800/30, no apiKey, no `/v1`.
- `qwen3.8-flash-next-radiance` has NO provider at all. Its three catalog rows
  stay registered on purpose — the accepted loud-refusal shape (ruling 4b); the
  agent-side prose is cf-178 C04's.

**Evidence: one file became a record.** `evidence/radiance-peers-expected.yaml`
is now the retirement RECORD: it carries `peer_retired: true`, `retired_by` and
`retired_provided_by`, and its `models_states` stays APPEND-ONLY and UNEDITED.
`radiance_peers_evidence()` REQUIRES the marker (an unmarked file would read as a
live hop spec and get the hop put back); `expected_radiance_peer()` is gone. The
honest-id duty that loader used to gate lives on the SURVIVING lane family
instead: `radiance_lane_peers_evidence()` now runs the D26 laws (models_allowed is
the union of the chain; `models_must_include` is exactly one id and equals the
newest state), refuses a `peer_retired` file, and `expected_radiance_lane_peer()`
carries the one-id present-tense equality. Every lane file already satisfied
those laws, so the promotion cost no fixture edit and guards five hops instead of
one. Chronology is still NOT a loader duty — it is `tests/cf178-hop/surface.sh`
H2's history-first leg plus the catalog conformance pin (N1).

**The new standing invariant (D36).** `test_peer_uniqueness.py` asserts, over
both cluster renders AND both goldens, that no model id has more than one provider
peer (`llama_swap_testlib.duplicate_peer_models`). This is the control that did
not exist when the tree drifted into the D32 shape: chart pytest, the radiance
chart's 392 and the hop suite all stayed green through it. Its land-asserts plant
a synthetic second hop on every source (so the one-peer gpu-ai render has teeth
too), a re-added `peers.radiance`, and a provider-less honest id. Cross-peer
uniqueness is deliberately NOT duplicated as a bash arm (D36: the render layer is
its home); `tests/pipeline-models/surface.sh` M9-C and `tests/cf178-hop` H3/H7
pin the narrower D35 facts (retired key absent, sole provider) on the values and
record sides, which the pytest layer reads as fixtures, not as authority.

**Re-pinned arms (all five baseline reds are green).** `test_radiance_peer.py`
T1 split into the retirement leg and the survivor block-exact leg (floor 0, not
the retired hop's 5); T3's golden key set is SEVEN; T4's derived proxy equality
re-anchors on `radiance-long-context` and its own evidence file.
`test_config_parity.py`'s gpu wave is seven keys and `_assert_radiance_hops`
dropped both the retired case and the D28/D35 named host exception — the general
`gpu-<key>` law already pins the host D35 named. `test_catalog_contract.py`'s
no-phantom arm swapped the radiance routing authority for the dated
`CF178_D35_UNROUTABLE_IDS` set (derived: record ids minus everything a live hop
advertises) and gained an injection control.
`test_flashnext_blast_radius.py`'s carve states lost `radiance` from every prefix
and refuse the key outright; `test_c03_ac3_gpu_render_preserved` derives the wave
from `RESTING_RADIANCE_LANES` at seven keys.
`charts/radiance/tests/test_peers_stability.py` compares the record's union as a
SET (N2 — the loader's union law is order-insensitive, so a re-wrap is not a
change in meaning).

**Baseline counts after this round.** `charts/llama-swap/tests`: 539 collected —
530 passed / 9 skipped (was 530 collected: 5 failed / 516 passed / 9 skipped).
The +9 are new arms, not re-counted old ones: `test_peer_uniqueness.py` 7, the T1
split 1, the catalog injection control 1. `charts/radiance/tests`: 392 (unchanged).
`tests/cf178-hop/surface.sh`: 16 ok (was 13) — H2 gained the lane-file present-tense
plant, H3 gained the retired-re-add and orphan-provider controls. H1/H2/H3 now run
on `peers.radiance-long-context` (checkers take the hop key as an argument; the
laws are the ones round 1 pinned).
`tests/pipeline-models/surface.sh`: bare 9 ok; M9 green (was red on the retired
hop); M8's first red is the C05 prose leg in `.rulesync/skills/pipeline-models/`
— C04's ownership, not a serving fact.
### 13.5 cf-161 D40 landing round — the NINE-key wave, the boot-now lane, the D40 re-freeze (test session, 2026-12-08)

*[Read this section beside §13.6: the key counts below are main's lineage, where
`peers.radiance` was still live. The merged tree is eight keys, not nine.]*

**The wave.** The owner's batched D40 round lands the EIGHTH radiance release,
`radiance-q435` (Qwen4-35B-A3B, TP1, the single-card `amd.com/gpu-w7900` pool,
served id `qwen4-35b-radiance`), and swaps the `radiance-q27` LANE's pack to
`qwen3.8-27b-iq8r-v4.rad` — the two TP2 siblings keep the dflash rung by the
same ruling, so one lane's pack moves, not the family's.

**Evidence FIRST (law order, D13).** New single-source file
`evidence/radiance-q435-peers-expected.yaml`: proxy
`http://gpu-radiance-q435.default.svc.cluster.local:8000` (no `/v1`), one-id
models wave, timeouts 1800/30 cloned from fn, floor `priority? = 0` (its own
default rung under the ruled 2/0/0 trio), keyless. The values hop conforms to it.

**The boot-now lane, and why `RESTING_RADIANCE_LANES` stays at FIVE.** D40
ships q435 at `replicas: 1` by owner ruling — the fleet's only exception to the
resting-lane law. Putting it in the RESTING tuple would have made every
resting-posture leg (replicas-0 truth, 502-while-idle, the scale-act sentence)
lie about a lane that boots, so the testlib gains a second tuple,
`BOOT_NOW_RADIANCE_LANES`, and a derived `EVIDENCED_RADIANCE_LANES` union. The
legs that mean "which lanes own one-key evidence" read the union
(`radiance_lane_peers_evidence`'s gate, the parity hop loop, the blast-radius
carve's per-hop check, the catalog phantom allowlist); the legs that mean
"resting" still read the five.

**[2026-12-08 cf-161 D42, dated — the tuple is SIX now; the paragraph above is the
D40-day record.]** The owner ruled the park after the q435 boot receipt refused the
W7900 (the loaded kernel libraries have no gfx1100 row for this model's trunk op
forms), so `radiance-q435` now HOLDS the posture it was excluded for failing: it joins
`RESTING_RADIANCE_LANES` (six names) and `BOOT_NOW_RADIANCE_LANES` is empty. That is
the split working, not a bend in it — it exists precisely so a lane moves between the
tuples when its boot state moves, and everything that means "owns one-key evidence"
reads the derived `EVIDENCED_RADIANCE_LANES` union, which carries the same six names
either way. No wave set, golden key set or phantom allowlist moved, and no leg count
changed: radiance 418 passed, llama-swap 521 passed / 9 skipped at these bytes.

**Wave sets and the golden.** `_assert_strata_peers` (gpu) and
`test_t3_golden_relocation_shapes` now pin the NINE-key subtree (eight radiance
hops + strata), derived from the evidenced tuple rather than a fresh literal;
`test_flashnext_blast_radius`'s sanctioned `wave` follows the same union. The
gpu golden's peers subtree took its surgical one-block edit (`radiance-q435`,
floor 0) — the paired obligation §1 and C03/C04 established: rendered bytes for
the new hop only, never a full re-capture that would fold roster drift in.

**Catalog axis (pipeline-models mirror).** `test_catalog_family` counts the
family row-count state machine DERIVED (15 unrouted → 21 at C04 → 24 at D40,
three rows per routed trio) so a half-landing still reddens; the named
no-cheap-queue set gains its third lane; the tie-set leg reads the M9 array with
comment lines skipped (a bracketed dated rider was being parsed as an empty pair)
— eleven named pairs over five zero-low lanes. `surface.sh` M9 re-freezes with
the q435 trio (`CTX_BY_ROW` at 1048576 — the family's SECOND divergence, with its
own planted-collapse tooth), census 24, floors to eight, shadow/matrix and
serving-authority bars extended, and both frozen deltas (M8-A2, M9-B) advanced
past the new trio so the live delta stays EMPTY.
### 13.6 cf-178 × cf-161 merge — the EIGHT-key wave, one derived authority (test session, 2026-12-08)

§13.4 and §13.5 are each a true record of the lineage they were written on. The
merge lands both changes at once — cf-178 D35 retires `peers.radiance` and cf-161
D40 lands `radiance-q435` — so the wave at these bytes is neither seven nor nine.

**The wave, from the merged files (not from either record).**
`services/gpu/prod/values.yaml` and `tests/golden/gpu.config.yaml` both carry
exactly EIGHT peers, and the values↔golden parity leg (`golden_peers == peers`)
holds on them:

| peer key | floor `priority?` | advertised id |
|---|---|---|
| `radiance-q27` | 4 | `qwen3.8-27b-radiance` |
| `radiance-flash-tp1` | 3 | `qwen3.8-flash-next-radiance-tp1` |
| `radiance-q27-tp2` | 2 | `qwen3.8-27b-radiance-tp2` |
| `radiance-q27-i4r` | 1 | `qwen3.8-27b-radiance-i4r` |
| `radiance-i4r` | 0 | `qwen3.8-flash-next-radiance-i4r` |
| `radiance-long-context` | 0 | `qwen3.8-flash-next-radiance-long-context` |
| `radiance-q435` | 0 | `qwen4-35b-radiance` |
| `strata` | — (no filters block) | the five strata ids verbatim |

`peers.radiance` is the key that is NOT in that table: cf-178 D35 retired it, and
the D35 legs (`radiance_peers_evidence()` demanding `peer_retired`,
`retired_peer_absent`, the M9-C unit that runs AHEAD of the lane loop) are what
keep it out. `qwen3.8-flash-next-radiance-long-context` has exactly one provider,
`radiance-long-context`.

**One authority for the hop legs.** `EVIDENCED_RADIANCE_LANES` (§13.5) is the
single source every hop/parity leg iterates: `radiance_lane_peers_evidence`'s
membership gate, `_assert_radiance_hops`'s cases, `test_t3_golden_relocation_shapes`'s
per-lane loop and both derived key sets, and the blast-radius `wave`. Where §13.4
spelled those against `RESTING_RADIANCE_LANES` or a literal key list, the merged
code reads the union instead; the two tuples are equal today (`BOOT_NOW_RADIANCE_LANES`
is empty per D42), so no wave set moved — only the spelling, and it is now a
derived one. `RESTING_RADIANCE_LANES` stays the authority for the RESTING-POSTURE
legs (replicas 0, 502-while-idle, the scale-act sentence), which is the split's
whole point.

**`expected_radiance_peer()` stays deleted.** Restoring it to satisfy a nine-key
hunk would resurrect the hop the owner retired; the retirement is enforced as an
absence, never as a shape comparison, so no resolution in this merge may re-add it.

**Baseline at the merged bytes.** `charts/llama-swap/tests`: 539 collected — 530
passed / 9 skipped / 0 failed (identical to §13.4's post-round total: the q435
legs ride existing parameterized loops, they add no new test functions).
`tests/pipeline-models/surface.sh`: 9 ok on the default M1–M7 walk; `M8` and `M9`
green run explicitly (`CF143_BASE_SHA` unset, so M8's range half self-skips), and
the M9-C peers unit was re-checked for teeth against planted faults — a wrong
ladder floor, a missing ladder entry, a second provider of the honest id and a
re-added `peers.radiance` each redden it.

### 13.7 cf-161 D55 landing round — the NINE-key capture, the parked-at-landing lane, the D55 re-freeze (test session, 2026-12-10)

**The wave.** The owner rulings of 2026-12-09/10 land the NINTH radiance release,
`radiance-q435-tp2` — the q435 model's TP2 sibling on the two-card `amd.com/gpu-r9700`
pool (served id `qwen4-35b-radiance-tp2`, the `qwen4-35b-a3b-iq5r-df2.rad` pack,
KV `i4r` at the FAMILY window 262144, `RADIANCE_TP_WIRE wht6` per TP2 sibling
grammar, spec 3, authored seqs 16, sampler 0.7/0.8/20/0.05, NO hc env — the fused
pair is native on RDNA4), PARKED AT LANDING at `replicas: 0` by the ruling
("that scale=0") — the first lane whose landing commit carries no boot-now
exception at all, so it joins `RESTING_RADIANCE_LANES` (SIX names) directly and
`BOOT_NOW_RADIANCE_LANES` keeps its single member (`radiance-q435`, booted since
D46). `EVIDENCED_RADIANCE_LANES` derives to SEVEN and every hop/parity/phantom
leg follows with no leg edit.

**Evidence FIRST (law order, D13).** New single-source file
`evidence/radiance-q435-tp2-peers-expected.yaml`: proxy
`http://gpu-radiance-q435-tp2.default.svc.cluster.local:8000` (no `/v1`), the one-id
models wave, timeouts 1800/30 cloned from the siblings, floors
`"priority?": 0` / `"max_tokens?": 2048` (the D47 clamp rides every qwen4 hop),
keyless. The values hop conforms to it — the hop comment dev authored names this
file as its single source.

**The golden and the capture.** `golden/gpu.config.yaml` took its surgical
one-block peers edit (the ninth hop, rendered bytes only — the §1 paired
obligation, never a full re-capture); `test_t3_golden_relocation_shapes` and
`_assert_strata_peers` derive the key set from the evidenced tuple, so the
capture reads NINE keys (eight radiance hops + strata) with the same single
authority; the blast-radius `wave` states list is gpu-AI-side and moved not at
all. The `radiance` retirement legs stand unchanged.

**Catalog axis (pipeline-models mirror).** `test_catalog_family` counts the
family row-count state machine DERIVED (15 → 21 at C04 → 24 at D40 → 27 at D55),
the named no-cheap-queue set gains its FOURTH lane, and the tie-set closure moves
to SIXTEEN pairwise names (the q435-tp2 trio against every zero-low lane). M9
gains the ninth LANES row as the ruled MIRROR trio 2/0/0 — its urgent 2 repeats
the TP1's rung instead of taking rung 1, and the leg states that as the
pairwise-NAMED mirror rung (the same name-the-pair mechanism ACCEPTED_LOW_TIES
uses; every other urgent collision and any non-decreasing step between rungs
still reddens, rung 1 stays empty BY ruling). M8-A2 and M9-B re-freeze their
frozen-delta bases with the ninth trio (same one-step-up precedent); the census
moves 24 → 27. `test_rope_channel`'s per-row ctx map gains the tp2 arm BEFORE
the q435 arm — `qwen4-35b-radiance-tp2` contains `qwen4-35b-radiance` as a
prefix, and a prefix walk that tests the shorter family first misreads the tp2
trio as the 1M lane (the drift this ordering refuses). The pair law joins the
qwen4 pair as DATA with a fifth_plant on the KV axis (the pair declares seqs,
so the DEFAULT seqs plant would land inside its set — the D36 lesson, restated).

**Known-red after this wave (the #208 class, owner-side).** `charts/radiance/tests`
lands at baseline parity PLUS the parameterization facts: the `.github/workflows/`
tree was retired by #208 (owner ruling 2026-12-09), so every `.github`-reading leg
stays red at baseline AND the lane-parameterized `test_c05_ci_extracts_and_renders_each_new_lane`
gains a tenth same-class failure on the new lane's parameter — the lane registry,
not the workflow, parameterizes it, so a green 9-lane leg would require weakening
the test (forbidden). The render-witness re-aim is an owner/coord decision.
