# TEST_SPEC — charts/litellm (cf-179, agent-test session)

AM-17 owner-review rename: the chart moved `charts/ai-router` → `charts/litellm`
(release identity litellm, seat Application/Service gpu-litellm; the PUBLIC
ingress host ai-router.spencerslab.com and the ingress subdomain key stay).
Dated amendment lines below keep their then-current paths as written — they are
history, not stale cites. The suite file NAMES stay (`airouter_testlib.py`,
and the carried tests/services/ai-router-{trio,contract}.sh): the trio's
subject is the ai-router HOST, and the plan/STATE/runbook test inventory cites
keep zero churn.

Feature: `.agents/plans/2026/2026-12-cf-179-feat-implement-litellm/`
Scope: the pytest contracts for chunks **C01** and **C02**, written before any
dev edit. Like the llama-swap TEST_SPEC (§ lineage), these tests are the
immutable contract for `agent-dev`/`agent-review`: a test judged faulty
routes back to the test session, it is never edited by the coder.

## 1. Environment laws (AGENTS.md + FRICTION — non-negotiable for a run)

```sh
export PATH=$HOME/.local/bin:$PATH          # helm lives at ~/.local/bin; without it suites mass-skip
helm dependency update charts/litellm       # fresh worktrees: app-template tgz before lint/render
python3 -m pytest charts/litellm/tests -v   # per-DIRECTORY only (basenames duplicate across chart suites); python3, never bare python
```

The render recipe is the plan-Commands sets plus the AM-19 post-mint salt leg
(`airouter_testlib.CANONICAL_SETS` — domain, clusterName, bitwardenIds.litellm,
bitwardenIds.litellm_salt_key: the two-entry ES post-68043c71e needs both test
UUIDs set or the salt remoteRef renders the chart placeholder). Parity is
parsed-YAML equality, never
bytes (toYaml drops comments — TEST_SPEC §1 law inherited from llama-swap).

## 2. Files

| file | chunk | arms |
|---|---|---|
| `airouter_testlib.py` | C01+C02 (+cf-205 era) | render helpers, route-separator derivation (OQ-8), catalog reader (D16 source), pure checkers, live re-probe record; cf-205 adds the grouped `ROUTE_SUFFIXES_*` waves (the authorized alias surface, grouped so a short census names the chunk that owes the rows), the per-lane effort vocabularies (`EFFORT_VOCABULARY`/`EFFORT_LANE_DEFAULT`, RESEARCH R1 §1) and the live lane top rungs (`lane_top_rungs`, read from the catalog trio `-urgent` rung) |
| `test_render.py` | C01 | AC1 lint+render, AC2 sentinel absence, AC3 dir-mount + reloader, AC4 image/port/probes/strategy + `gpu-litellm` service naming (AM-17 rename era), AC5 master-key secretKeyRef + ExternalSecret shape + no-UUID sweep, AC6 D-8 gate pair, AC7 security context, env-posture + starter master-key floor |
| `test_alias_surface.py` | C02 (+D42a era, +cf-205 C01–C04 + C07 era) | AC1 (≥8 lanes / host set derived from the gpu charts keys / wire ids = catalog / 7200 timeouts / global timeouts), AC3 (rungs vs catalog `limit.context`), AC5 (no `default_reasoning_effort`, effort only in `litellm_params`; OQ-9 budgets planning=xhigh (D-P17) research/explore=medium; code/runner/flash-local carry NO override — D21), AC6 (metrics allow-list + posture), AC7 (class `extra_body.priority` at the catalog trio rungs — read live), radiance-ONLY census `test_radiance_only_d42a` (19 rows: 9 lane-* + 10 route:*, ZERO llama-swap/passthrough rows — D42a retirement, re-plant teeth) + the retired `test_passthrough_group` slot asserting the empty surface, compat aliases + wildcard ban. Every arm has an in-memory planted falsifier. cf-205 era (2026-12-11) adds `test_c01_effort_lane_vocabulary` (every `reasoning_effort` byte in the whole model_list names a word of its lane — lane derived from `api_base`, unprobed lanes reported not graded), the `test_c02_*` role×difficulty SNAPSHOT (lane / effort-or-omission / priority, the coord rows cross-read live against the catalog trio top rung, the coord-hard cell pinning the owner's `xhigh` typo ruling), the `test_c03_*` tier arms (eight new tier rows + the frozen `route:urgent`/`route:low` pair + stamp scope + tier completeness + the no-composed-names guard), `test_c04_*` (client-side `variants` word sets on the 26 new catalog rows only) and `test_cf205_alias_trio_parity` (chart alias == catalog row == pipeline-models doctrine row). `test_radiance_only_d42a`'s census now DERIVES from the lib's suffix groups (60 routes / 69 rows at ticket end) and its message names the chunk that owes any missing group. The C07 wave-7 era (D-P32) adds `ROLE_TIER_MATRIX_SNAPSHOT` + `test_c07_role_tier_matrix_snapshot` (the 24 composed role×tier rows as bytes + their 8 D15 entries), extends `STAMPED_SUFFIXES` by the 24, re-scopes `test_c03_no_composed_alias_names` to defer to the authorized tuple, and grows the parity/variant/placement loops over the new group (see §5ter-C07) |
| `test_uniqueness.py` | C02 AC2 | exposed-name uniqueness (model_name ∪ model_group_alias), `cf179-fabricated-shadow` dual-kind control, group-twin control, and a plant that round-trips through a real `helm` render |
| `test_fallback_chain.py` | C02 AC4 (+D36/D41/D42a eras) | pre-call checks / router health flags / tuning keys, chain monotonicity + rung-adjacency + terminal 1048576 + full chat-group coverage + ZERO-passthrough law (D42a: the surface is empty and STAYS empty — re-introduction plants redden), falsifier set (down-rung / flags-off / terminal-chain / routing-flag misplacement / D41 scanner-reappears / D42a passthrough re-introduction synthetic plants), D41 REACTIVE-ONLY law (scanner pair ABSENT from general_settings by design — the probes crashed llama.cpp; routing+cooldown stay in router_settings), router rest, tokenizer & salt stances, and the D15 doctrine/safety-net/terminal comments read from the values SOURCE (toYaml strips comments — the render cannot carry that arm) |
| `test_config_golden.py` | C02 AC8 | golden presence (capture recipe in-file, red until C02 completion), normalized-YAML equality with path-level diffing, comparator self-proof |
| `test_mcp_surface.py` | D31/AM-16, re-pinned AM-19/AM-22/AM-23 (DB+SSO+mapping era) | MCP Gateway surface (six seeds, NO-HYPHEN boot law, credential-free walk, mcpServers=null gate) + ExternalSecret era posture (gate-off four direct LOGIN legs — CLIENT_ID on the sso item's username — mergePolicy Merge + composed-row census, gate-on overlay adds pg_password + composed DSN + parent-side store_model_in_db flip, env twelve rows (D40) + envFrom, four D24 UUIDs pairwise-distinct at both homes, teeth: re-comment/placeholder/twin-paste/retired-slot/claim-drift/role-mismatch) |

## 3. Name-spelling law (OQ-8)

`route:*` colon names are probe-gated; the hyphen fallback must not need test
edits. Hence: **no test hardcodes the separator**. `route_sep()` derives it
from the rendered surface (mixed separators = "half a sweep landed" red); the
catalog⊆config parity (`tests/litellm-catalog/surface.sh`) sets-compares the
DERIVED alias names. A colon→hyphen flip therefore reddens exactly two
surfaces — the config and the catalog rows — never this suite's code.

## 4. Red/green posture at test-write (2026-12-09, before any dev chunk)

`charts/ai-router` does not exist yet, so EVERY arm here is designed-red with
an implementation-missing message naming C01 or C02 — the designed shape for
this ticket (cf. llama-swap TEST_SPEC §3). Nothing may be weakened to go
green. Expected completion bars: after C01 → `test_render.py` fully green,
C02 suites red (no alias surface); after C02 → this directory fully green
(the golden arms green at C02 capture time); `charts/llama-swap/tests` stays
green across the whole ticket (byte-frozen surface, D14 — C02 AC9).

## 5. Deviations / re-expressions (flag disagreements to coord NOW)

1. **C02 AC4's "comments present"** is checked against `charts/litellm/values.yaml`
   text, not the render: Helm `toYaml` emits no comments, so the render can
   never carry that arm (same class as the llama-swap TEST_SPEC §5 notes).
2. **`route:flash-local`'s budget — PINNED as lane default (coord ruling
   2026-12-09, DECISIONS D21):** the approved OQ-9 table covers the role
   routes; flash-local is the kickoff combination route and carries NO
   injected effort param, pinned by `check_budgets` beside code/runner.
   (Interim state before the ruling: the arm was omitted pending confirmation;
   the sim re-verified the pinned shape CLEAN in both OQ-8 spellings.)
3. **Per-deployment 7200 pin scoped to lane deployments** + global router/
   request timeouts + "never set below 7200 anywhere" — the C02 task texts
   carry the per-deployment pair for lanes; passthrough entries stay free to
   ride the global.

## 5bis. Amendments (coord-routed validation_at_fault, applied by this session)

* **AM-1 (2026-12-09, C01 dev db8115801):** `test_render.py::test_ac5_master_key_secret_shape`
  read `entry["sourceRef"]["remoteRef"]` — TEST-FAULTY. external-secrets v1
  `StoreSourceRef` carries only {storeRef, generatorRef}; `remoteRef` is the
  data-ITEM-level sibling (all ~40 repo ExternalSecrets, the qdrant idiom
  C01.md names, and the shipped chart agree; a nested copy is CRD-pruned →
  live OutOfSync war). Amended to `entry["remoteRef"]`; the arm's INTENT is
  unchanged bit-for-bit (bitwarden-login store + remote key ==
  `.Values.bitwardenIds.litellm` render value + property `password` — the
  AM-18 reopen #3 re-scope: the built-in password of the item's own LOGIN;
  the arm graded the then-shipped bitwarden-fields/`api_key` pair at write
  time). Verified
  against the shipped render before AND after: the nested path KeyErrors on
  it (the dev's red, reproduced), the sibling path passes, and a planted
  wrong item-level `remoteRef.key` (out-of-tree chart copy) reddens the arm.
  Post-fix bars: test_render 12/12 green, 18 C02-side reds unchanged in
  message-class (implementation-missing, naming C02).
* **AM-2 (2026-12-09, C01 review APPROVED round, two test-side minors):**
  M1 — `tests/agent-board-coord/agents-md.sh` c7 admit widened
  `charts/ai-router/tests/*` → `charts/ai-router/*` (cf-143
  `charts/radiance/*` new-chart precedent): C01's changed-path set equals
  its declared scope exactly (verified census: plan folder + chart tree +
  tests/ only), and the chart CONTENT stays owned by this directory's C01
  arms — a scope statement, not a content exemption. M2 —
  `test_alias_surface.py::check_timeouts_global` failure message re-read
  `cfg['litellm_settings']` unguarded (designed-red KeyErrors instead of
  printing): now reads the guarded value. Both falsifier postures verified
  intact post-fix (the M2 tooth plants through the same checker; c7's
  push-argocd comment-only pin untouched).
  Bars after AM-2: agents-md.sh 14/14 GREEN at CHUNK_BASE=8555ec278 incl.
  c7 over db8115801; suite 18F/18P with ZERO KeyErrors — every designed red
  prints its message; test_render 12/12.
* **AM-3 (2026-12-09, C02 review carries, coord-routed, shell-side only):**
  (1) `tests/services/ai-router-contract.sh` checklist widened 11→13 items —
  new item 11 proves reasoning-effort ARRIVAL (planning alias with a client
  that sends nothing → the Loki StandardLoggingPayload line joined on
  x-litellm-call-id must show effort=high applied; code alias must show the
  lane default, D21) and new item 12 takes the per-lane
  `reasoning_effort_levels` vocabulary receipt that D23's clamp deferral
  depends on (one probe per level off the research alias + one over the
  large-context alias; references the grep-visible
  `reasoning_effort_levels ... C07` WHY line in values.yaml; pinning
  levels+rounding rides a follow-on card ONLY on this receipt). GO/NO-GO
  renumbered 13; items 1-10 unchanged so cross-refs (colon verdict=5, chain
  probes 8a-c) stay valid. Offline-safe: checklist mode prints text + rc 0,
  live arms still skip with named notes.
  (2) `tests/litellm-catalog/surface.sh` gained `--keep-going` (reviewer
  friction: c1's fail() hid the c3/c4/c5 verdicts): arms moved to functions,
  each run in a subshell whose fail() exit is captured; default mode is
  behavior-identical (first FAIL, rc 1, same lines — verified byte-stable
  across runs), keep-going runs every wanted arm and prints
  `MATRIX: c1=.. .. c5=..` then exits 1 iff any failed. Current-tree
  matrix: c1/c2 FAIL(C04 not landed) c3/c4 PASS c5 FAIL(C04-NOT-LANDED).
  Teeth posture intact (all five plants unchanged). No pytest file touched
  (AM-3 is shell-only); suite posture confirmed unchanged by re-run.
* **AM-4 (2026-12-09, D24 delivery-path ruling, C03 dev 246ea7182 evidence,
  coord-routed):** (1) trio c4 checker widened to BOTH UUID homes — the
  top-level `bitwardenIds.litellm` (the sentinel-pairing home the trio law
  always checked) and the per-app `ai-router.bitwardenIds.litellm` (D24: the
  ONLY block that reaches the release via the appset element values,
  searxng precedent); pending posture (commented OQ-2 line) still merge-safe;
  the synthetic both-forms teeth (top-only GREEN, per-app-only GREEN,
  planted-absent RED) run in every state (no longer conditional on the owner
  UUID) and immediately caught the checker's own latent UUID-shape bug
  (`(-[hex]{4}){4}$` demanded 8-4-4-4-4; UUIDs are 8-4-4-4-12 — never fired
  before because the pending posture skipped the shape check). (2)
  `ai-router-contract.sh` checklist 13→14 items: new item 13 names BOTH
  D24 legs for owner leg 1 (uncomment the top sentinel AND add/confirm the
  per-app twin, verify greps included, /tmp delivery experiment cited via
  D24); GO/NO-GO renumbered 14, items 1-12 stable; count fields and the
  live-skip note updated. (3) While opening c2's teeth (first run that got
  past the trio delegation), the teeth caught a second latent self-bug: the
  c2 mini-detector's exit convention was INVERTED (0 meant violation) — fixed,
  and both the main arm and the mini now assert the `openaiBaseApiUrl:` KEY
  value (a surviving comment mention can no longer mask a retargeted line).
  Bars after AM-4: trio 7/7 ok PASS (was 6 ok + a conditional teeth-skip);
  contract static: c1 ok, c2 main+teeth ok, c3 designed-red via catalog
  delegation (C04 pending); checklist mode 14 items, byte-stable; pytest
  36/36 untouched and green; aislop clean on both scripts.
* **AM-5 (2026-12-09, C03 review minors M1-M3, coord-routed):** (1)
  `tests/agent-board-coord/agents-md.sh` c7 admits
  `custom-values/gpu/prod-values.yaml` — C03's declared third leg
  (chunks/C03.md "Files in scope"), the FRICTION-line-13 per-ticket admits
  class, one-path form of the cf-55 custom-values/infra precedent; era note
  + both verdict-string unions updated. Bar: 14/14 GREEN at
  CHUNK_BASE=8555ec278 through c7 at 246ea7182 (was RED on the C03 commit).
  (2) contract checklist item 10 re-worded (M2): the 2 h ServerTransport
  lands ONLY on the cluster-HOP doc ai-router.gpu.<domain> — verified
  against the gpu render (public ai-router-ingress carries no annotation,
  hop doc carries default-llama-timeouts@kubernetescrd;
  generic-ingress.yaml:16 hop arm) — the probe now names the hop URL,
  embeds the render grep as its own pre-check, notes the public path rides
  Traefik defaults, and folds in the homepage/DNS-annotation-free render
  confirmation (reviewer suggestion). Numbering stable, 14 items.
  (3) trio c4 gained the D24 divergent-pair law (M3): both homes present
  with different UUIDs reddens (D24-LEG-DIVERGENCE); teeth now five probes
  (four synthetic cv states): top-only/per-app-only/equal-pair GREEN,
  planted-divergent/planted-absent RED (all re-proven, direct negative
  controls run too). Bars after AM-5: agents-md 14/14; trio 7 ok PASS (the
  tooth widened the existing teeth line, no new ok count); contract static
  unchanged (c3 designed-red, C04 pending); checklist 14 items byte-stable;
  pytest 36/36; aislop clean on all three scripts.
* **AM-6 (2026-12-09, C04 dev's three validation_at_fault items, adjudicated
  independently then repaired):** (1) catalog c5 TEETH: the planted sk- row
  lands BEFORE the real `"apiKey": "{env:GPU_AI_API_KEY}"`, so a
  parsed-settings reader sees last-wins and the plant is shadowed — the
  mini-detector false-reded ("escaped") while the MAIN arm (raw whole-text
  `sk-[A-Za-z0-9]` rule) does catch it (dev's proof accepted, re-run here).
  Teeth now mirror the main arm's actual rule and prove BOTH directions:
  planted copy fires it, shipped file passes it (plus an EMPTY-verdict guard
  against a vacuous plant). (2) llama-swap no-phantom law gained its FIFTH
  serving authority — the ai-router render's route-alias surface (model_name
  ∪ model_group_alias, OQ-8 separator-neutral), read LIVE through
  airouter_testlib's canonical render (explicit sys.path reach for
  per-directory runs), self-emptying per the suite's own doctrine (chart
  absent / lib not loaded => empty => route rows fall back to phantom-red;
  a present chart with a broken render fails LOUD); a parity assert (catalog
  route rows == live alias surface, baseline-aware so control injections
  still reach the phantom verdict) self-proves the wiring every pass; the
  control arm gained direct teeth: route-shaped invention refused, surface
  non-empty, census pinned. 530 passed / 9 skipped restored, zero new test
  ids. (3) pipeline-models M8/M9 frozen delta re-frozen one step up per the
  cf-161 D40 chain precedent (dev's validated candidate applied): the base
  gains the ten route:* rows; the four stale "cf-161 D40 re-frozen base"
  error strings now name the cf-179 C04 chain head (improvement over the
  candidate — a future refusal cites the right base). Teeth re-proven: the
  suite run against a planted-extra-row copy reddens M8 AND M9 (M9's delta
  leg isolated via the extracted body: planted-add reddens, dropped route
  row reddens, clean copy green). Bars after AM-6: catalog MATRIX
  c1..c5 ALL PASS (default 9 ok rc 0, kg rc 0, byte-stable); llama-swap
  530/9; pipeline-models bare 9 ok + M8 M9 2 ok; contract static rc 0 fully
  green (C04's landing flipped c3/c4) — suite summary 5 ok (its own five
  arms; the 13 previously cited is the stdout leaf-line aggregate: the
  delegated trio-seats leg prints 6 lines and the delegated catalog-parity
  leg 2 through the delegating ok arms, plus the 5 own arms — both numbers
  honest, different scopes); trio 7 ok; ai-router pytest
  36/36; agents-md 14/14; aislop clean on all touched files.
* **AM-7 (2026-12-10, C06 hand-back carries, dev 00542959d, coord-routed):**
  (1) `tests/services/litellm-dashboards.sh` c3's no-renovate leg was
  VACUOUS (F16): the regex anchored `^    litellm:` at FOUR spaces while the
  house dashboard entries sit at SIX (`radiance`/`radiance-fleet`/`litellm`
  under `inference:` at 4) — proven never to match the shipped file or a
  planted copy. Re-anchored by DERIVED indentation (no hardcoded depth
  recurrence): locates the unique bare `litellm:` key line LOUD on ambiguity,
  scans the contiguous comment block above it plus the body down to the next
  same-or-shallower sibling (verified to reach the entry's end — the C06
  comment block + inline json). Teeth added in the suite's native folded
  style, all three reason-checked: planted `# renovate` ABOVE the key and
  INSIDE the body each redden with the annotation reason (comments are
  invisible to the YAML parse, so they grade exactly one leg), and a tampered
  preserved entry reddens with PRE-DRIFT — the fingerprint legs' own tooth.
  (2) c4's `charts/*.tgz` probe was always-false on this zero-dependency
  umbrella (no `dependencies:` in Chart.yaml, no charts/ dir) and printed a
  skip note CLAIMING the legs were skipped while lint+template actually ran
  and passed — not a vacuous arm (the legs are real and can fail), but a
  misleading note; the gate now fires only when the umbrella declares
  subcharts and their tarballs are absent. Arm audit of the rest: c1/c2
  teeth verified live (plants caught with reason checks), fingerprints
  self-proven by the new tamper tooth. No silently-vacuous arms remain.
  Bars after AM-7: dashboards 4 ok rc 0 (was 4 ok with one armed-leg-lie and
  one always-false skip line); `tests/agent-board-coord/agents-md.sh` c7
  gained the cf-179 C06 per-ticket admit for services/monitoring/prod/
  values.yaml (chunks/C06.md "Files in scope" first leg; the FRICTION-line-13
  class, C03-review-M1 form — the arm was RED on the landed C06 commit
  without it; its CONTENT is owned by litellm-dashboards.sh c3's pre-C06
  fingerprints, so the admit is a scope statement, not a content exemption);
  full battery unchanged-green — catalog kg all-PASS, trio 7, contract
  summary 5 ok (13-line stdout aggregate, per the AM-6 correction),
  pipeline-models 9+2, ai-router pytest 36/36, llama-swap 530/9, agents-md
  14/14 at CHUNK_BASE=8555ec278; aislop clean.
* **AM-8 (2026-12-10, D25 pinned-label-truth realign, C06 review + coord
  ruling, test lane FIRST):** (1) dashboards c2 whitelist widened for the
  D25 histogram truth — `_bucket/_sum/_count` accepted for EXACTLY the two
  `_histogram_factory` families named by the review (TTFT :755, queue
  :1043-49); a suffix on a counter family still refuses (surgical, teeth
  re-proven: TTFT_bucket plant GREEN, proxy_total_bucket plant RED with
  UNKNOWN). NIT-1 closed: a FOREIGN-METRICS leg (identifier followed by `{`
  or `[` must be litellm_*) with a planted node_load1 proven to redden with
  its own reason; residual documented (a bare instant-vector arg with neither
  brace nor range — no such shape exists in this dashboard). Suffix stripping
  fixed to real lengths (_bucket/_count are 7 chars, _sum 4 — an early
  [: -6] version mis-cut and the hist tooth caught it). (2) contract
  checklist 14→15 items: NEW item 15 = the /metrics LABEL CENSUS (boot-posture
  Loki scan for the PrometheusLogger ValueError, curl scrape, awk per-family
  label census, per-FAMILY subset comparison vs the config's include_labels,
  receipt into the ticket as the D25 erratum's live confirmation + T1 label
  authority) — GATE: runs BEFORE item 14's GO, stated in item 14's text, the
  header run-order law, and the skip note; numbering 1-14 stable. (3) pytest
  audit: only test_alias_surface.py carried the old posture — check_metrics'
  union floor realigned to the D25 truth {requested_model, model_id,
  fallback_model} (the old six-label union was the RESEARCH Q4 erratum's
  footprint; family-specific labels are guaranteed per family, not by union),
  and the NEW D25_EMITTED table + check_label_truth +
  test_d25_label_truth_allow_list_is_emitted_only turn the boot hazard
  (ValueError at PrometheusLogger init, prometheus.py:1369-72/:1456-65) into
  a test-caught defect: per-family include ⊆ emitted at v1.113.0, table
  transcribed from the review notes (self-proved — the arm's violation list
  reproduces the review's offender list exactly). Teeth both ways: a
  compliant per-family split (the concrete repair shape, also guidance for
  the config lane) passes the same checker; a planted client_ip reddens.
  client_ip/user_agent exclusion and require_auth teeth untouched; golden,
  render, chain and uniqueness suites audited AGNOSTIC (no label pins) and
  left alone. DESIGNED-REDS left for the config round (both name D25/C02):
  test_ac6_metrics_block (union lacks fallback_model — the chain-view
  addition) and test_d25_label_truth_allow_list_is_emitted_only (every
  offending group/family pair). Posture: 35 passed / 2 designed-failed; the
  config repair + golden re-capture flips them green.
* **AM-9 (2026-12-10, C06 fix round fe2c80818 + C02 config repair dc6714ce8,
  candidate /tmp/opencode/dashboards-reanchor-candidate.sh adjudicated):**
  The AM-8 hist accept-plant died on its own shipped-text needle (the D25 fix
  round correctly deleted every bare HIST reference — the plant's anchor was
  the deleted shape; the pre-named re-anchor remedy fired, exactly the
  friction the plants' needle-anchor design invited). Adjudication: the
  candidate (queue `_sum`→`_count` accept plant) is functionally correct
  today but keeps the failure class — a legitimate `_sum`→`_bucket` move
  re-expires it. Applied an improved shape instead (teeth design is the test
  session's): the HIST accept plant, a new bare-HIST REFUSE plant, and the
  NIT-1 foreign plant now APPEND a synthetic harness panel carrying their own
  exprs — zero dependence on which spellings the shipped panels use; the two
  remaining substitution plants anchor only REQUIRED families whose presence
  the coverage arm machine-guarantees every green run (a vanished anchor is
  itself a red, never a silent no-op). The checker gained the last MAJOR-2
  law: a BARE name on a HISTOGRAM family now REFUSES with UNKNOWN (a bare
  histogram selector exports no series — the permanently-empty panel AC2
  exists to refuse; the fix round shipped zero bare HIST refs so the law
  bites only on regressions). Durability ladder applied: synthetic-append >
  required-family substitution > optional-family substitution (retired) >
  content-shape needle (retired). Bars after AM-9: dashboards 4 ok byte-stable;
  ai-router pytest 37/36 GREEN (the two AM-8 designed-reds flipped with the
  config repair — the D25 pin's compliant-overlay shape matches what shipped);
  catalog kg c1..c5 all PASS; trio 7; contract 5 (checklist 15); pm 9+2;
  llama-swap 530/9; agents-md 14/14; aislop clean.
* **AM-10 (2026-12-10, D26 test-lane batch — round-2 review structural
  carries; config eb3c5f665, dashboard fe2c80818):** (1) NEW c5 CROSS-SURFACE
  ARM in tests/services/litellm-dashboards.sh — the dead-panel class killer:
  c2 grades NAMES against the tag whitelist, but a whitelisted family the
  router config does not ENABLE exports nothing, and every prior arm stayed
  green on such a panel. c5 derives the queried families from the shipped
  exprs (histogram + _total suffixes stripped to the family — derived, never
  a second list) and asserts queried ⊆ the prometheus_metrics_config enabled
  set (charts/ai-router/values.yaml groups' metrics lists; currently 12).
  File-based checker (AM-7 idiom) so the teeth run the same code; the plant
  is an AM-9 synthetic panel querying litellm_spend_metric — REAL tag family,
  c2-whitelisted, config-DISABLED — proven c2-GREEN + c5-RED(DEAD-PANEL) on
  the same copy, which is exactly what makes the bite cross-surface-only.
  Shipped passes: 11 queried ⊆ 12 enabled. (2) HISTOGRAM_FAMILIES widened to
  the FIVE whitelisted histogram families (TTFT, queue, the three latency
  metrics — NIT-2 verified at the tag; none queried today, the law bites on
  regression); litellm_in_flight_requests DROPPED from the whitelist (defined
  but never created at the tag — a slot for it invites a dead panel; the new
  c5 arm is the structural guard against that whole class). (3) NIT-3 stale
  texts: this suite's header grouping claim rewritten to the D25/D26 truth
  (superseding the RESEARCH Q4 model_group claim it still carried), and the
  contract item-15 chain-view reference now names chain_view, the group as
  the repaired config ships it. Suite bar moved 4→5 ok; dispatch/usage widened
  c1..c5. Bars after AM-10: dashboards 5 ok rc 0 byte-stable; pytest 37/37;
  catalog kg c1..c5 all PASS; trio 7; contract 5 (checklist 15); pm 9+2;
  llama-swap 530/9; agents-md 14/14; aislop clean.
* **AM-11 (2026-12-10, C05 validation_at_fault carry, cf178-hop H6 era-pin):**
  `CHUNK_BASE=8555ec278 tests/cf178-hop/surface.sh` H6 reddened 15/16 —
  attribution RE-VERIFIED before writing: the only protected path moved since
  the base is `.opencode/opencode.jsonc`, touched by exactly one commit
  (21e852ad4, C04, reviewed+APPROVED), diff 76 insertions / 0 deletions —
  precisely the D16 additive route-rows + env-interp class. H6's intent is
  freezing surfaces NO chunk owns; cf-179 legitimately owns the catalog now
  (it is the alias front's second surface), so the blanket freeze was stale —
  but the file stays protected: applied a cf-159-C28-style grammar pin (the
  era-admit idiom, preferred over loosening the set or per-ticket base
  scoping — the suite diffs one BASE by design and re-scoping would let each
  era freeze itself). The pin admits the C04 delta class ONLY: zero removed
  lines (any deletion of BASE-era content = T1 scope = red) and every added
  line matching route-row/modelID/name/limit.context/apiKey-env-interp/
  comment/brace shapes. Plant-proven in a throwaway worktree (main tree never
  touched): off-grammar addition (homepageEnabled) RED; BASE-era row removal
  (whisper) RED with the REMOVED leg; planted sk-shaped literal RED with
  OFF-GRAMMAR; a charts/radiance Chart.yaml touch still reddens the BLANKET
  leg (freeze intact for every other protected path); clean control green.
  Deleting C04's OWN added lines stays H6-green by design (BASE-diff scope
  cannot distinguish a smaller C04 delta) — that class is caught by the
  catalog suite's c1 parity arbiter (alias without a catalog row =
  CAT-INCOMPLETE), the intended layered defense. Bars after AM-11: hop 16 ok
  at CHUNK_BASE=8555ec278 (c04-pin-ok 76/0), full battery unchanged-green.
* **AM-12 (2026-12-10, C07 carry round — runbook §8 routed texts):** (1)
  agents-md c7 per-file admit for .agents/notes/2026-12-10-cf-179-ai-router-
  transition-contract.md — the C07-declared transition runbook on the
  dev-writable notes surface (ticket folder and tests/** are DENY for the dev
  role; §8 records the host-drift fact: the runbook session's floor denied
  .agents/plans while the roster said allow, D22 class); era comment + case
  line + both verdict-union strings, the C03/C06 per-ticket form. Bar met:
  14/14 at CHUNK_BASE=8555ec278 through HEAD 992c88131. (2) Five checklist
  text corrections from the runbook §8, numbering/count fields stable (15
  items): item 8a chain-fire filter model_group=<route> → requested_model=
  <route> (D25: fallback families emit requested_model/fallback_model, never
  model_group — the alias arrives AS requested_model); item 15a kubectl -n
  gpu-ai-router → kubectl --context gpu -n default (the release namespace is
  default per services/gpu/prod/values.yaml:113 — verified in-file before
  editing; runbook §8); item 15c ten metrics → TWELVE (post-D26 enabled
  census; latency_metrics group carries the TTFT/queue histogram pair); item
  15d model_group wording to the D25 truth (deployment_total_requests, among
  the latency row only TTFT — queue does NOT emit it — matching the
  D25_EMITTED table in test_alias_surface.py); the header's chunks/C07.md
  cite fully prefixed (C06 NIT). Bars after AM-12: agents-md 14/14; contract
  static rc 0 5 ok (verdict-stable; only the delegated pytest's timing line
  moves); checklist 15 items byte-stable; full battery unchanged-green
  (dashboards 5, trio 7, kg all-PASS, doctrine 5, pm 9+2, model-routes 12,
  loops 6, reconcile 15, hop 16, drift 5, card-reconcile 6, pytest 37/37,
  llama-swap 530/9); aislop clean.
* **AM-13 (2026-12-10, C07 review carries — MAJOR-1 half + MINOR-3 half):**
  (1) Checklist item 15d's model_group emitter set CORRECTED to the THREE
  families my own D25_EMITTED table lists (test_alias_surface.py:172-173,180:
  deployment_total_requests, deployment_failure_responses, TTFT — the
  deployment pair ride the deployment_metrics group,
  charts/ai-router/values.yaml:80-88); the AM-12 wording ("among the latency
  row only TTFT") dropped failure_responses while claiming table-consistency
  — that claim is corrected here (the review caught the checklist text lagging
  the table, not the table being wrong; the per-family config pin and the
  dashboards arms were already consistent with THREE emitters). (2) The
  run-order law now carries TWO exceptions AND, per the review's own finding,
  it previously existed ONLY as a source comment — the printed checklist never
  stated it; added a RUN ORDER paragraph to the print_checklist heredoc (the
  owner-facing artifact): (i) item 13 (owner-leg-1 key delivery) lands before
  the payload probes (items 5-12, 15a) because a not-yet-keyed router answers
  them with misleading 401s — posture artifacts, not contract failures;
  (ii) item 15 passes before the item 14 GO. The source-comment law and the
  live-skip note were synced to the same two exceptions. Verified: printed
  output grep-shows both corrected texts; 15 items; checklist + static
  verdict-stable ×2; cross-checked the config's D26 comment (:112-115: the
  metrics list doubles as the ENABLED set, unlisted families gate to
  NoOpMetric) — the census's emitted-ceiling framing stands. Bars after
  AM-13: contract static rc 0 5 ok x2 (verdict-identical), checklist 15 items
  byte-stable x2 with both texts in the printed artifact, full battery
  unchanged-green, aislop clean.
* **AM-14 (2026-12-10, C07 round-2 review adjudication, pre-merge owner-prose
  fix):** checklist item 13's "Until the UUID lands BOTH LEGS STAY commented"
  falsified by the shipped tree + D27 (only the top-level sentinel exists
  commented at custom-values/gpu/prod-values.yaml:13; the per-app ai-router:
  twin does NOT exist to "stay" anything — the owner ADDS it at mint). The
  sentence is owner-facing at the DEPLOY stage (item 13 preconditions items
  5-12/15a), i.e. it ships through the exact moment the owner reads it — the
  review ruled REPAIR NOT a T1 ride; reviewer's suggested text landed verbatim
  in spirit: top-level leg stays commented, per-app (b) block ADDS as part of
  this leg (D27 cite), merge-safe parenthetical retained. Single-site fix —
  grep proved no mirrored copy of the sentence survives in the test suite
  (the other 'both legs' hits are unrelated suites' vocabulary). 15 items and
  the byte-stability laws unchanged; bars after AM-14: contract static rc 0
  5 ok, checklist 15 items byte-stable x2 with the corrected sentence in the
  printed artifact, full battery unchanged-green.
* **AM-15 (2026-12-10, era re-pins after the owner-ruled cf-179 rebase onto
  origin/main c31bcd99b):** main #213's ninth radiance lane radiance-q435-tp2
  (three catalog trio rows + the gpu charts: seat) rode the rebase into the
  BASE; cf-179's 6ea268ccb mirrored the lane into the router config and
  68e21fe44 (owner ruling, Deployment) added the gpu-ai-mcp remote-provider
  block. Re-pins, all DATED, all teeth re-proven by planted copies in a
  throwaway worktree (main tree untouched, tree removed after): (1) catalog
  c3 census 24/8 -> 27/9 with the ninth SNAPSHOT trio (q435-tp2 2/0/0,
  parked-TP2 shape read from the landed catalog) — extra-row plant REDDENED
  (28/9 + reshape), the in-suite deleted-row tooth re-proven against 27;
  (2) trio c2 charts-base fingerprint d7a62f38... -> dd882bc2... (25 keys
  minus ai-router; radiance-q435-tp2 joins the vanished-enumeration, the
  appset KEEP dict and the ok-line; "exactly ONE key" law UNCHANGED —
  q435-tp2 rides the base, ai-router stays the only ticket addition) —
  plants: removing charts.ai-router REDDENS CHARTS-ABSENT, removing the
  pre-existing searxng seat REDDENS CHARTS-DRIFT; (3) contract c2 catalog
  census 27 -> 30 row-lines (27 live trio + 3 commented vllm) + "9 trios"
  texts; (4) cf178-hop H6 catalog pin widened with the SECOND dated era class
  (gpu-ai-mcp block line-shapes incl. the url literal — an era pin freezes
  the shipped shape; a host move is its own era edit) — plants: homepageEnabled
  addition REDDENED OFF-GRAMMAR against the widened grammar, whisper-row
  removal REDDENED REMOVED; landed delta grades 'c04-pin-ok (104 added, 0
  removed)'; (5) the suite-era base MOVES: CHUNK_BASE for hop/agents-md and
  the other range suites is now the rebase base c31bcd99b — at the stale
  8555ec278 override hop reddens on the BLANKET leg (main #213's own
  charts/radiance files show as protected drift), which is correct behaviour
  for a wrong base, not a pin fault (FRICTION line 2's recorded value belongs
  to the coord's file; handed back in RESULT). Sweep proved no other tests/**
  pin cites the 8-trio/24-row era or the old fingerprint (vision's 24 rows is
  a different census, untouched). cf179-router-doctrine (llama-swap-era prose,
  D17) and the loops digests verified still byte-green UNTOUCHED. pipeline-
  models needed NO re-pin (main #213's own lane re-pinned M8/M9; green at
  HEAD). Bars after AM-15 (all at era base c31bcd99b where base-sensitive):
  catalog kg c1..c5 ALL PASS (c3 teeth ok), trio 7, contract static 5 +
  checklist 15 byte-stable, hop 16, agents-md 14, dashboards 5, doctrine 5,
  pm 9+2, model-routes 12, loops 6, reconcile 15, drift 5, card-reconcile 6,
  llama-cutover 5, pytest ai-router 37/37; llama-swap 528P/2F — the two
  KNOWN main-side reds (test_vllm_disable_contract reads
  .github/workflows/vllm-render-tests.yaml, archived to .github_old/ by the
  2026-12-09 Actions retirement; explicitly left to their lane, not cf-179
  test-surface).
* **AM-16 (2026-12-10, card re-open per D31 — test-lane authored suite +
  mint-package checklist growth):** NEW charts/ai-router/tests/test_mcp_surface.py
  (2 tests, pytest 37->39) covering the two implementer commits — 89ae5dd4f
  (MCP Gateway config surface) and 2dcbd77a1 (Postgres PREP). Graders are
  pure over the rendered config (testlib falsifier law — plants in-memory,
  never on disk): [1] mcp_servers renders as the top-level MAP with the
  owner-seeded SIX exact (names, urls, transport http, auth_type none — the
  seed set IS the D31 ruling); [2] the NO-HYPHEN boot law (LiteLLM
  validate_mcp_server_name rejects the MCP_TOOL_PREFIX_SEPARATOR '-',
  mcp_server/utils.py:549-568, values.yaml:39-42 law comment); [3] the
  credential-free recursive key walk (any key/token/authorization/secret-
  bearing key in the map is loud); [4] teeth all three ways: renamed
  hyphenated seed REDDENED NO-HYPHEN, dropped seed REDDENED SEED-MISMATCH,
  planted api_key REDDENED CREDENTIAL; [5] the with-gate: mcpServers=null
  renders NO mcp_servers key at all (configmap template :16-19). Task-B leg:
  ExternalSecret renders EXACTLY the LITELLM_MASTER_KEY leg (salt/DB entries
  are Helm-comment gated = absent pre-mint), container env stays the shipped
  four (a bare DATABASE_URL opens Prisma at boot regardless of the flag,
  proxy_server.py:1905-1915), store_model_in_db STAYS false (D2), the
  sextet = 3 chart placeholders + 3 commented custom-values sentinels
  asserted present-COMMENTED and ABSENT-uncommented (pre-mint posture per
  D24/D27/AM-14). Contract checklist item 13 grew to the D31 MINT PACKAGE:
  the Bitwarden item `litellm` carries FIELDS api_key AND salt_key (salt_key
  strong-random NOW — immutable once the first DB key lands, pinning pre-T2
  costs nothing); at mint uncomment AS ONE PACKAGE (top-level sentinel +
  per-app twin + salt ES entry + salt env entry; AM-18 reopen #3 re-scoped
  the shape to TWO separate LOGIN items, each value carried in that item's
  built-in PASSWORD field — the printed item follows the new truth, the
  one-package mint stance holds); the litellm_database_url
  lines STAY COMMENTED until T2 provisions live Postgres (source law cited
  in the item). 15 items, numbering and RUN ORDER unaffected; source comment
  + offline skip note synced (the MINOR-3 four-places discipline). NIT-D1:
  the AM-15 'REDDENENS' typo fixed to REDDENS. Bars after AM-16: pytest 39/39,
  contract static 5 ok, checklist 15 items byte-stable x2, full battery
  unchanged-green at base c31bcd99b (incl. rulesync generate --check and
  aislop ci --changes 0/0/0).
* **AM-17 (2026-12-10, owner-review round, second card reopen — chart rename
  sweep):** the dev commits 0c9e94a24 (charts/ai-router → charts/litellm,
  app-name and seat identity litellm/gpu-litellm), 7e653e558 (comment era),
  b4ae8634b (app-template 5.4.0) and e754038fe (dashboard moved from the
  inline values entry to services/monitoring/prod/dashboards/litellm.json +
  the umbrella ConfigMap + provider/mount wiring) land the rename; this test
  lane swept every fallout. Semantics pinned: PUBLIC ingress host
  ai-router.spencerslab.com, the ingress subdomain key ai-router and its
  serviceName: ai-router STAY (owner ruling — only the ingress carries the
  public name); the backend literal moved gpu-ai-router → gpu-litellm; the
  charts: key and per-app custom-values twin key moved ai-router → litellm;
  Loki pod label is now app_kubernetes_io_name="litellm". Test edits:
  testlib RELEASE litellm + canonical render + cites; test_render AC4 grades
  the two release identities (litellm→litellm, gpu-litellm→gpu-litellm);
  trio c1 wants gpu-litellm:4000 on the unchanged ai-router host pair, c2
  exclusion key + appName moved (base hash dd882bc2 SURVIVES — the key swap
  left the 25-key minus-added set byte-identical), c4 per-app twin home
  litellm.bitwardenIds; contract checklist paths/names re-homed (15 items,
  RUN ORDER untouched) and its deployment_metrics cite corrected to
  values.yaml:137-145 (the :80-88 cite was stale pre-rename — it predates
  the D25 block landing at :111-121); catalog surface.sh renders
  litellm/charts/litellm; llama-swap fifth-authority path moved;
  litellm-dashboards.sh RE-HOMED c1/c2/c5 to the file + ConfigMap chain
  (c1 grades the rendered ConfigMap equals the file bytes), c3 keeps both
  pre-fingerprints — minus-litellm providers verified byte-equal to the
  original df365b2f wrapper (no re-freeze, one ruled provider entry added),
  minus-litellm dashboards map unchanged b3425d3c — plus new tamper teeth;
  agents-md c7 admits charts/litellm/*, services/monitoring/prod/dashboards/*
  and the umbrella ConfigMap template (old admits kept as dated history).
  AM-17/D33 residue micro-carry (runbook lane, at 93d7abf12): printed checklist
  item 15a's namespace cite re-derived services/gpu/prod/values.yaml:113 ->
  :116 (the seat entry lines shifted with the rename; :116 verified in-file —
  the AM-13/14 dated bullets keep their then-current :113 as history).
  Suite FILE names stay (ai-router-trio.sh, ai-router-contract.sh,
  airouter_testlib.py): the trio's subject is the ai-router HOST and the
  cited test inventory keeps zero churn. Bars after AM-17 (base c31bcd99b
  where base-sensitive): pytest 39/39, trio 7, catalog kg ALL PASS, contract
  static 5 + checklist 15 byte-stable x2, dashboards 5, cutover 5, doctrine
  5, pm 9+2, cf178 model-routes 12 / loops 6 / reconcile 15 / hop 16,
  drift 5, card-reconcile 6, agents-md 14, llama-swap 528P/2F-known/9S,
  helm lint+template legs, rulesync generate --check, aislop ci --changes
  0/0/0.
* **AM-18 (2026-12-10, card reopen #3 — dev 0f82858b2, two-item/password
  mint semantics):** every LiteLLM secret is now its OWN Bitwarden LOGIN
  item and the ExternalSecret reads that item's built-in password (store
  bitwarden-login, property: password — charts/searxng/templates/
  secret-searxng.yaml:145-156 precedent, store templates :14/:38; the
  bitwarden-fields store resolves ONLY custom fields, so a password leg
  must never name it — the shipped secret-litellm.yaml header carries that
  store law). Test lane follows the dev's expected-red list: test_render
  AC5 grades store bitwarden-login + property password; test_mcp_surface
  Task-B remoteRef property password (sextet/custom-values arms unchanged —
  the three-way placeholder/sentinel SHAPE is identical, only the item
  semantics moved); the D31 one-package law survives RE-SCOPED: mint TWO
  LOGIN items together (e.g. litellm-api-key + litellm-salt), each value
  in its item's password, salt immutable once DB rows exist — and the
  printed item 13 now carries the owner-facing GENERATION LAW (api_key
  'sk-' + >=32 hex via openssl rand -hex 24; salt openssl rand -hex 32;
  both opaque to LiteLLM, whitespace-free [0-9a-f] recommended for the
  YAML/shell chain). Contract header/skip-note synced (the MINOR-3
  four-places discipline: source comment, printed item, skip note,
  TEST_SPEC). Bars after AM-18 (base c31bcd99b where base-sensitive):
  pytest 39/39, trio 7, catalog 9 ALL PASS, dashboards 5, contract static
  5 + checklist 15 items byte-stable x2, cutover 5, doctrine 5, pm 9,
  model-routes 12, loops 6, reconcile 15, hop 16, drift 5, card-reconcile
  6, agents-md 14, llama-swap 528P/2F-known/9S, helm legs, rulesync
  generate --check, aislop ci --changes 0/0/0.
* **AM-19 (2026-12-10, card reopen #3 — mint landed at 68043c71e/D34,
  post-mint re-pin):** the owner landed the mint package in-git: two LOGIN
  items (litellm-api-key + litellm-salt), each delivered as ITS OWN item id
  at BOTH D24 homes (custom-values top-level pair + the new per-app
  litellm: block in services/gpu/prod/values.yaml — appset-charts merges
  ONLY that block into gpu-litellm), the ES now ships TWO UNCOMMENTED entries
  (LITELLM_MASTER_KEY + LITELLM_SALT_KEY, both bitwarden-login/property
  password), the pod env carries both, and the DATABASE_URL leg stays
  Helm-commented (DSN parked until T2 — the at-boot Prisma law unchanged).
  Test lane follows the dev's expected-red list: CANONICAL_SETS gains
  bitwardenIds.litellm_salt_key=test-uuid (the salt remoteRef renders the
  chart placeholder when unset — placeholder-handling class, AC2's law is a
  sentinel-free render, so the test sets it rather than loosening the arm);
  test_taskb flipped to the post-mint truth (two-entry data legs, env five,
  salt env UNCOMMENTED, DSN arms KEPT, custom-values key+salt lines asserted
  uncommented-with-UUID-shape through a pure grader whose in-memory plants —
  re-commented salt line, un-substituted placeholder — must and do redden,
  plus the D24 twin-pair equality leg reading services/gpu/prod/values.yaml
  and refusing a twin-side database_url leg); chart-values arm UNCHANGED
  (the three chart placeholders stay the shipped default even post-mint —
  UUIDs are custom-values property, D27). Line-cites shifted by the mint's
  values.yaml header rewrite: DATABASE_URL law :23-27 -> :29-34, MCP
  hyphen law :39-42 -> :46-49, deployment_metrics group :137-145 ->
  :144-152, nameOverride :661 -> :668 (gpu values :116 UNMOVED — the mint's
  insertion sat below the charts block). Contract item 13 gained the dated
  STATUS line (LANDED — the item VERIFIES rather than instructs: ES
  Synced=True, secret + env carry both keys) with the procedural text kept
  as the redo-path, and its pre-mint "does NOT exist yet" fact re-worded to
  redo-path tense. 15 items + RUN ORDER intact. Bars after AM-19 (base
  c31bcd99b where base-sensitive): pytest 39/39, trio 7, catalog 9 ALL PASS,
  dashboards 5, contract static 5 + checklist 15 byte-stable x2, cutover 5,
  doctrine 5, pm 9, model-routes 12, loops 6, reconcile 15, hop 16, drift 5,
  card-reconcile 6, agents-md 14, llama-swap 528P/2F-known/9S, helm legs,
  rulesync generate --check, aislop ci --changes 0/0/0.
* **AM-20 (2026-12-10, hotfix reopen #4 — branch RESET to origin/main
  6a5a1b5b6 + live-boot-crash hotfix d53796408, D36):** v1.113.0 source truth
  moved the health-probe pair: background_health_checks + health_check_interval
  are read by the PROXY from general_settings (proxy_server.py:7402/:7405, loop
  gate :2130) — under router_settings health_check_interval is a named-INVALID
  key whose boot path RAISES (:7532-7535, the live CrashLoop; ROUTER_INIT_ARGS,
  router_api.py:231-296) and background_health_checks is warn-and-ignored
  (:7536-7538); enable_health_check_routing IS a Router arg and STAYS in
  router_settings. Test lane: check_chain re-homed to the read paths AND grew
  the dated D36 PLACEMENT LAW (pair absent-from-general_settings reddens; pair
  present-in-router_settings reddens per key with the validator reason; routing
  flag pinned in router_settings AND refused in general_settings) — two new
  teeth tests plant BOTH directions (pytest 39->41); golden/config.yaml was
  re-captured by the dev commit itself (its arm passed untouched). Era
  re-pins post-merge: dashboards PRE_DASHBOARDS_SHA b3425d3c -> 26b1d7f9 —
  main #219 (0f544c77c, owner fleet-pin ruling cf-161 D58) legitimately moved
  inference.radiance.url v2.7.0->v2.9.0 (single-entry delta verified; AM-21
  MINOR-R6-3 dated correction — the moved key is inference.radiance, NOT the
  URL-less radiance-fleet inline entry);
  PRE_PROVIDERS_SHA df365b2f UNMOVED (#219 moved no provider — the carry's
  suspicion was the dashboards map, not the providers list; the c3 fail message
  now prints the checker reason instead of pointing "above"). BASE LAW moved:
  branch reset means the cf-179 base era c31bcd99b is superseded — hop and
  agents-md run CHUNK_BASE=6a5a1b5b6 (verified green there; the trio/contract/
  catalog fingerprints need NO move: #219/#218 landed no change on their
  graded surfaces, verified by their green runs at this base). Bars after
  AM-20: pytest 41/41, trio 7, catalog 9 ALL PASS, dashboards 5, contract
  static 5 + checklist 15 byte-stable x2, cutover 5, doctrine 5, pm 9,
  model-routes 12, loops 6, reconcile 15, hop 16 (base 6a5a1b5b6), drift 5,
  card-reconcile 6, agents-md 14 (base 6a5a1b5b6), llama-swap 528P/2F-known/
  9S, helm legs, rulesync generate --check, aislop ci --changes 0/0/0.
* **AM-21 (2026-12-10, reopen #5 — D37 alias host at e80d95cd7, round-5/6
  wording carries):** owner ruling D37 landed litellm.spencerslab.com as an
  EQUAL ALIAS of the same gpu-litellm release (ai-router stays primary, no
  redirects; D37 supersedes the D14 one-public-host posture for this pair
  only). Trio: check_hosts gained the alias arm (want-pair census
  litellm.<domain> + litellm.gpu.<domain> -> gpu-litellm:4000, hop carries
  the inherited 2 h ServerTransport) and check_hub the litellm twin block
  (target gpu, crowdsec + both allowlists, NO SSO lines — HUB-SSO-ALIAS);
  PRE_HOSTPAIRS_SHA re-frozen 74ed1e37 (14-pair era) -> 204e5e77 (16-pair
  D37 era, TEACHING design chosen: the census keeps excluding only the
  ai-router primary — graded semantically — and now INCLUDES the alias pair
  by owner ruling, so any unannounced pair move, alias included, reddens
  PRE-DRIFT; proven by a new plant appending an unplanned host block, plus
  an alias-service-swap plant reddening LITELLM-SERVICE — trio 7 -> 9 ok).
  Contract c1 delegation wording names the alias pair; checklist legs
  untouched (15 items, RUN ORDER, byte-stable x2 — alias moves are
  behavior-identical to owners). Review carries: MINOR-R6-2 fixed the
  routing-flag misplacement MECHANISM (the proxy's :7409/:7439-7440 read
  DOES honour a general_settings seat — the finding now teaches
  double-seating/split-seat ambiguity, the D36 class in embryo; pin
  unchanged); MINOR-R6-3 corrected the #219 provenance at three sites —
  the moved key is inference.radiance.url, the radiance-fleet inline entry
  has no URL; MINOR-R5-1 added the distinctness leg to leg_grades (key and
  salt must not share an item id — twin paste renders master==salt) with a
  twin-paste tooth; NIT-R5-2 made AC5 select the master entry by
  secretKey==LITELLM_MASTER_KEY explicitly (post-AM-19 both entries are
  bitwarden-login, the store-name selector stopped discriminating).
  BASE LAW: chunk era moved — hop and agents-md run CHUNK_BASE=34d0a2e56.
  Bars after AM-21: pytest 41/41, trio 9, catalog 9 ALL PASS, dashboards 5,
  contract static 5 + checklist 15 byte-stable x2, cutover 5, doctrine 5,
  pm 9, model-routes 12, loops 6, reconcile 15, hop 16, drift 5,
  card-reconcile 6, agents-md 14, llama-swap 528P/2F-known/9S, helm legs,
  rulesync generate --check, aislop ci --changes 0/0/0.
* **AM-22 (2026-12-10, the D38+D39 big wave — 7b3fff9c0 CNPG rail, c390367d4
  DB flip, ef2fcf486 native OIDC):** the DB+SSO era landed. Shaped truth:
  root database.enabled gate (chart default FALSE — a standalone render stays
  fully DB-less; gpu seat TRUE — CR + flip land together, D38); the DSN is
  COMPOSED in the Secret template (postgresql://litellm:<litellm_pg
  password>@gpu-pg-litellm-rw...:5432/litellm — password rides VERBATIM, the
  URL-safe mint law; the whole-DSN litellm_database_url slot RETIRED, its
  custom-values line replaced by a dated retirement comment); SSO is native
  OIDC (D39): the litellm_sso LOGIN item delivers GENERIC_CLIENT_ID from the
  item's USERNAME and GENERIC_CLIENT_SECRET from its password, the three
  realm endpoints + PROXY_BASE_URL=https://ai-router.<domain> compose
  parent-side (single session origin; the alias keeps serving the API).
  RATIFIED POSTURE — mergePolicy: Merge on the ES target.template: the
  shipped shape is direct legs + a template block adding composed rows; with
  the default Replace the rendered Secret would LOSE the direct legs, and
  the alternative (repeat every leg in the template) would place secret-
  bearing refs and literals on shared lines that the aislop security gate
  flags — the repo's own scanned ruling (cf-179 D39 session): Merge keeps the
  direct legs owned outside the template and clears the gate 0/0/0; the
  test arm pins mergePolicy==Merge so a flip to Replace reddens.
  Test lane: CANONICAL_SETS grew to the four-item render (pg+sso test UUIDs;
  header recipe note fixed — it had drifted); test_taskb re-pinned wholesale
  to the era (gate-off four-leg render + gate-on OVERLAY: fifth pg_password
  leg, composed DSN row, store_model_in_db flips true parent-side; env census
  nine rows + envFrom litellm; retired-comment sweep incl. the D31-era
  '# DATABASE_URL:' line now GONE from values; leg_grades widened to FOUR
  keys with pairwise-DISTINCTNESS — MV7's law grown to the era — plus four
  teeth: re-comment, placeholder, twin-paste, retired-slot resurrection; the
  resurrection plant derives its UUID at runtime — a literal UUID in the
  chart tree would trip AC5's own no-UUID sweep, caught in-session);
  test_alias_surface ac6 reads store_model_in_db from general_settings (D36
  home) and refuses the inert litellm_settings copy; GOLDEN RATIFIED — the
  dev's re-capture (flagged exception to the authorship law) re-run
  independently in this session: byte-identical (sha 9efe15d9...).
  Contract item 13 re-cast as the FOUR-ITEM VERIFY (ES Synced x2 incl.
  gpu-pg-litellm-secret, gpu-pg-litellm-1 Ready, pod stable post-Prisma-
  migration with the NOTES.txt convergence law, /sso/key/generate 302 ->
  login.<domain>/realms/SpencersLab, LiteLLM_SSOConfig rows==0 (env-authority
  drift law, D39), SSO users <=5 free band), generation law kept as the
  rotation redo-path, 15 items + RUN ORDER + byte-stable x2 intact. Era:
  agents-md c7 admits the two D38 umbrella templates (pg-litellm{,-secret}.
  yaml, dated per-file, pg-coder family precedent); BASE LAW moved with the
  reset+releases — CHUNK_BASE=$(git merge-base origin/main HEAD) =
  34d0a2e56 (hop H6 carries the dated AM-22 move note; its in-suite plants
  re-prove the add-only law every run; line-cites re-derived: hyphen law
  :69-72, deployment_metrics :187-195, nameOverride :712, gpu seat namespace
  line :123). Bars after AM-22: pytest 41/41, trio 9, catalog 9 ALL PASS,
  dashboards 5, contract static 5 + checklist 15 byte-stable x2, cutover 5,
  doctrine 5, pm 9, model-routes 12, loops 6, reconcile 15, hop 16 (base
  34d0a2e56), drift 5, card-reconcile 6, agents-md 14 (base 34d0a2e56),
  llama-swap 528P/2F-known/9S, helm legs, rulesync generate --check, aislop
  ci --changes 0/0/0.
* **AM-23 (2026-12-10, D40 group-mapping wave — base 95cefc780, mapping
  commit 9e85f9f06):** SSO role mapping landed as three plain env rows:
  GENERIC_ROLE_MAPPINGS_ROLES='{"proxy_admin": ["litellm-admins"],
  "internal_user": ["litellm-user"]}' (ast.literal_eval-parsed; group values
  must BYTE-MATCH the realm groups, flat names), GROUP_CLAIM=groups (read off
  the ACCESS TOKEN — Keycloak UserInfo carries no groups, RESEARCH-SSO §9.2),
  DEFAULT_ROLE=internal_user (the absent-rows fallback internal_user_viewer
  is DEPRECATED, §9.0). AUTHORITY LAW recorded in the arm: a valid claim
  rewrites the DB user role at EVERY login (§9.1) — for mapped users the
  mapping, not manual /user/update, is the role authority. test_taskb: env
  census nine -> TWELVE (sorted list pinned from the render) + a pure
  grade_mapping over the three rows with teeth for BOTH drift classes
  (claim-name drift, realm-group byte-mismatch). §2 table row for this suite
  re-summarised to the era (it had drifted at AM-22). Contract untouched
  (checklist item 13's verify posture survives — the mapping rows are env,
  no new mint legs). BASE LAW unchanged in form: CHUNK_BASE=
  $(git merge-base origin/main HEAD) = 95cefc780 at this carry (the release
  bump rode main; hop H6's dated note carries the move habit). Bars after
  AM-23: pytest 41/41, trio 9, catalog 9 ALL PASS, dashboards 5, contract
  static 5 + checklist 15 byte-stable x2, cutover 5, doctrine 5, pm 9,
  model-routes 12, loops 6, reconcile 15, hop 16 (base 95cefc780), drift 5,
  card-reconcile 6, agents-md 14 (base 95cefc780), llama-swap
  528P/2F-known/9S, helm legs, rulesync generate --check, aislop ci
  --changes 0/0/0.
* **AM-24 (2026-12-11, D41 — background health-check scanner REMOVED, commit
  47a3ca2f2):** the owner prod report named the defect: the 300 s scanner
  fires one synthetic probe at every deployment each interval and those
  probes CRASH the llama.cpp engines llama-swap fronts. general_settings now
  holds ONLY master_key + store_model_in_db; the pair (background_health_checks,
  health_check_interval) staying UNSET IS the v1.113.0 off posture (the loop
  task is never created — :2130 gates on use_background_health_checks read at
  :7402, default false). REACTIVE-ONLY cooling: router_settings keeps
  enable_health_check_routing + cooldown_time 15 — a lane exits rotation when
  a REAL request fails and re-enters after the hold; a resting lane is
  discovered by its first real request (arena-pin cost, documented in the
  checklist item 8b rewrite). Test lane: check_chain's two pair arms FLIPPED
  to absence assertions (D41 REGRESSION finding if the scanner reappears in
  general_settings; the D36 router_settings boot-crash refusals stay enforced
  on paper — the re-enable recipe is general_settings + interval >= 600,
  never a re-home); direction-1 tooth RETARGETED (the copy-OUT plant lost its
  source keys — synthetic plants are strictly stronger):
  test_ac4_falsifier_scanner_pair_reappears plants scanner-ON into
  general_settings (D41 REGRESSION reddens) AND the pair into
  router_settings (both D36 findings redden); the routing-flag + cooldown
  arms and direction-2 falsifiers untouched per carry (stayed green).
  Header/PLACEMENT block/docstrings re-worded to D41; D36 stands as dated
  history. GOLDEN re-captured by the dev commit and RATIFIED by independent
  re-run — byte-identical, sha256 27d54b0e6d58… (prior era 9efe15d9…).
  Contract: c4 delegates by rc (10 functions in the file, suite-wide 41/41
  verified); item 8b rewritten to the reactive truth with the first-request
  arena-pin as the documented consequence and the values.yaml re-enable
  recipe cited. BASE unchanged: CHUNK_BASE=95cefc780 era (D41 rode the same
  branch era; merge-base verified). Bars after AM-24: pytest 41/41, trio 9,
  catalog 9 ALL PASS, dashboards 5, contract static 5 + checklist 15
  byte-stable x2, cutover 5, doctrine 5, pm 9, model-routes 12, loops 6,
  reconcile 15, hop 16 (base 95cefc780), drift 5, card-reconcile 6,
  agents-md 14 (base 95cefc780), llama-swap 528P/2F-known/9S, helm legs,
  rulesync generate --check, aislop ci --changes 0/0/0.
* **AM-25 (2026-12-11, D42a — llama-swap passthrough REMOVED, commit
  a1ca26e5e on base d9a498451):** owner ruling makes the router
  radiance-only: every gpu-llama-swap upstream row leaves the model_list
  (50 -> 19 rows = 9 lane-* groups + 10 route:* rows, aliases unchanged at
  9); audio/tag shapes hit llama-swap directly. Test lane: test_alias_surface
  retired the D7/C02 passthrough census into check_radiance_only (exact
  19-row census, lane/route prefix classification with zero remainder, no
  PASSTHROUGH_BASE api_base row anywhere, whisper-re-plant teeth redden the
  class AND count findings) — the test_passthrough_group NAME stays as a
  dated retirement slot asserting the empty surface (test inventory cites
  stay addressable); test_fallback_chain's chain-vs-passthrough arm flipped
  to the zero-passthrough law with a synthetic re-introduction tooth (plant
  whisper + point the chain at it -> the class finding fires); D15 doctrine
  needles untouched (still green). IMAGE pin v1.113.0 -> v1.113.2 (main
  renovate fleet rode the rebase; dated re-pin — upstream release notes for
  1.113.1/1.113.2 verified 2026-12-11 to touch NO prometheus/metrics,
  validator, health-loop or MCP surface, so the D25 label tables, the
  dashboards whitelist and every 1.113.0-tagged source dig stay valid as
  patch-series citations; a MINOR bump still forces re-derivation). Pin-era
  wording updated wherever it claimed 1.113.0 as CURRENT (testlib IMAGE,
  dashboards whitelist header + UNKNOWN-METRICS message, alias D25 header +
  D25 arm docstring); history citations stay. GOLDEN re-captured by the dev
  commit (passthrough rows gone) and RATIFIED by independent re-run this
  session — byte-identical, sha256 271f131ff14f… (prior era 27d54b0e6d58…). Contract: item 5 census prose -> 19-row radiance-only (aliases +
  lane groups, exact-once law, catalog c1 as the set); item 9 RETIRED-D42a
  dated and RE-SCOPED to radiance proofs a/b/c (lane completion, alias
  completion with effort injection, chain step witness) — slot kept, 15
  items + RUN ORDER + byte-stable x2 hold; live5 ok-line + header era synced
  (four-places). AM-25a ROUND-11 MAJOR-R11-1 dated correction: the LIVE
  /v1/models surface is 28 ids, not 19 — the 19 model_name rows PLUS the 9
  non-hidden model_group_alias ids (exposed_surface() law; registry lists
  aliases, hidden unset); item 5 and the live5 receipt re-worded, the
  model_list census of 19 in check_radiance_only stays correct (config rows,
  a different surface). SUITE COUNT: 41 -> 42 honest delta (test_radiance_only_d42a
  is NEW; the retired slots kept their names, nothing deleted). BASE LAW:
  CHUNK_BASE = merge-base origin/main HEAD = d9a498451 (hop 16 + agents-md
  14 verified there). Bars after AM-25: pytest 42/42, trio 9, catalog 9 ALL
  PASS, dashboards 5, contract static 5 + checklist 15 byte-stable x2,
  cutover 5, doctrine 5, pm 9, model-routes 12, loops 6, reconcile 15,
  drift 5, card-reconcile 6, llama-swap 527P/3F-known/9S — the two .github_old
  era reds PLUS test_strata_tuning_runbook::test_cf141_c04_runbook_shipped_state_leg,
  proven pre-existing at base d9a498451 in a throwaway worktree (rode in from
  main, cf-141 lane, not cf-179 test-surface — left red per law), helm legs,
  rulesync generate --check, aislop ci --changes 0/0/0.

## 5ter. cf-205 amendment (2026-12-11, agent-test for `.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/`)

The urgency + model-updates ticket writes its contracts into THIS suite (its
chunks name `test_alias_surface.py` for C01–C04), so the census and the alias
surface move here first and the bash surfaces follow in lockstep.

- **Authorized alias surface (the lib's law).** `ROUTE_SUFFIXES` becomes three
  named groups — 10 pre-cf-205, +18 role×difficulty rows (C02), +8 urgency-tier
  rows (C03) = 36 — and `check_radiance_only` derives its census from them:
  **45 rows = 9 lane-* + 36 route:***, replacing the 19-row D42a figure. The
  group split exists so a short census prints WHICH chunk owes the rows
  ("designed-red, still owed by cf-205 C03 urgency-tier rows") instead of
  reading as alias drift. `tests/services/ai-router-contract.sh` gained arm
  **c5**, which renders the config and pins the checklist's `/v1/models` prose to
  what the router will actually answer (28 → 46 ids when C02 lands, 54 when C03
  does); `tests/litellm-catalog/surface.sh` c2 gained the missing q435-rung
  falsifier and shares one `rung_mismatches` predicate between its arm and both
  teeth; `tests/cf178-hop/surface.sh` H6 admits the cf-205 variants grammar as a
  dated era class (insert a row's `variants` block ABOVE its `limit` line — the
  freeze is add-only and a comma on `limit` reads as a removal).
- **Red posture (wave-aware, same discipline as §4 and the cf-143 M-arm).**
  Designed-red NOW, each naming its chunk: `test_ac5_per_role_budgets` +
  `test_c01_effort_lane_vocabulary` (C01 re-words `route:planning` to `xhigh`),
  `test_ac1_alias_groups_present` + `test_radiance_only_d42a` + `test_c02_*`
  (C02's 18 rows), `test_c03_tier_*`/`test_c03_tier_name_completeness` (C03's 8
  rows), `test_c04_catalog_variant_vocabulary` + `test_cf205_alias_trio_parity`
  (C04's variants + doctrine rows). Green NOW and required to STAY green:
  `test_c03_frozen_tier_bytes` (the D-P13 byte freeze on `route:urgent`/`route:low`),
  `test_c03_priority_stamp_scope`, `test_c04_variant_presence_scope_is_catalog_wide`
  (zero `variants` on gpu-ai today), every pre-existing arm, and c1–c5 of the
  catalog suite including both c2 teeth. Because the whole plan is authored in
  one act, C02's review sees the C03/C04 arms red — those arms name their own
  chunk in the failure line, which is the designed shape, not a `validation_at_fault`.
- **Suite count.** 42 → **53** honest delta (11 new `test_c0*`/`test_cf205_*`
  arms; nothing deleted, no existing assertion loosened except the two the owner
  rulings order: the OQ-9 planning budget `high`→`xhigh` (D-P17) and the D42a
  census figures (D-P13/D-P14 rows)).
- **Golden.** Untouched by this act: the golden is rendered ConfigMap data and
  moves only with `values.yaml`, so each chart chunk re-captures it with its own
  commit via `test_config_golden.py`'s CAPTURE recipe (never hand-edited).
- **Two duties this test act surfaced by simulating the end state** (a
  throwaway worktree carrying a spec-conformant C01–C05 implementation, where
  the whole battery reads 53/53 pytest + every surface suite green; both duties
  are in a chunk's existing file scope, neither needs a plan change):
  1. **D15 chain coverage (C02 + C03).** `test_fallback_chain.py::test_ac4_chain_shape`
     is a shipped law — EVERY chat group below the terminal rung carries a
     `context_window_fallbacks` entry — so each new alias whose rendered rung is
     524288 needs `route:<x>: [route:large-context]`: the eight long-context role
     rows of C02 (`coord-hard`, `dev`, `dev-hard`, `review`, `review-hard`,
     `test-hard`, `deploy-hard`, `debug-hard`) and the three long-context tier
     rows of C03 (`interactive`, `high`, `normal`). The q435-rung rows sit on the
     terminal 1048576 and take NO entry (a terminal-rung entry is itself an AC4
     error). C02 AC3 runs the full pytest suite, so the 8 entries land with the 8
     rows, not later.
  2. **Doctrine placement (C04).** `tests/pipeline-models/surface.sh` M1[AC4]
     demands `Qwen Dense` and the hosted openrouter row inside one 600-char
     window and the shipped table sits at 594 — filing any of the 26 new alias
     rows BETWEEN `route:dense-local` and the `(hosted)` row reddens the bare
     doctrine suite C04 AC2 requires green. The new rows land ABOVE
     `route:dense-local`; `test_cf205_alias_trio_parity`'s placement leg enforces
     that with a message naming the window, so the constraint reads as a law
     instead of a mystery co-location red.
- **Era re-freezes this act performed** (test-session pins, each in the shipped
  precedent's style, all designed-red until the rows land): `tests/pipeline-models/
  surface.sh` M8-A2 and M9-B carry the cf-205 catalog base (26 new `route:*`
  rows, one step up on the cf-179 C04 base — the exact equality still refuses a
  row beyond it), and `tests/cf178-hop/surface.sh` H6 admits the `variants`
  grammar as a dated era class (insert a row's `variants` block ABOVE its
  `limit` line: `limit` is the last key, so after it the comma edit reads as a
  REMOVAL and the add-only freeze breaks).

### 5ter-C07: role×tier addendum (2026-12-12, agent-test wave 7, owner ruling D-P32)

The second reopen rules the agent routes to carry the URGENCY leg: 24 composed
`route:<role>-<tier>` alias rows + catalog twins + doctrine rows, each riding
its role's BASE-row lane and effort byte with `extra_body.priority` at the
Option-A rung (`.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/
chunks/C07.md`). The test-era moves, in the shipped patterns:

- **Authorized alias surface** grows a fourth group: `ROUTE_SUFFIXES_CF205_ROLE_TIERS`
  (24 suffixes — coord omits `-high`, the other five omit `-normal`, the
  minus-rows ARE the ruling) → **60 suffixes**, and `check_radiance_only`
  derives **69 rows = 9 lane-* + 60 route:***. `_owed_by`, the trio-parity loop,
  `check_catalog_variants`' added set and `check_doctrine_placement`'s
  between-set all iterate the new tuple, so the C07 rows are graded by the same
  census/parity/variant/placement laws as the C02/C03 ones.
- **New arm** `test_c07_role_tier_matrix_snapshot` + `ROLE_TIER_MATRIX_SNAPSHOT`
  (the 24-row table as bytes: lane / effort-or-OMIT / stamped priority, the 0s
  STAMPED per the landed `route:normal` idiom) + `check_role_tier_fallbacks`
  (the 8 dev/review D15 entries, the 16 q435 rows terminal and refused).
  Deliberately its own SNAPSHOT dict: `check_role_matrix` and
  `test_c02_coord_priority_is_the_live_top_rung` iterate `ROLE_MATRIX_SNAPSHOT`
  keys, and the 24 new keys must never enter them.
- **`STAMPED_SUFFIXES` +24** — the one leg the ruling INTENTIONALLY moves:
  every composed row stamps a rung, and `check_stamp_scope` grades every
  `model_list` row patternly, so the arm would red all 24 rows otherwise.
- **`test_c03_no_composed_alias_names` re-scoped** (the ruling amends the law
  it guards): the suffix leg defers to the authorized tuple; the `-(easy|hard)-`
  middle leg, the 3-segment model_list leg and the `dev-hard-high` tooth stay —
  difficulty×tier concatenation remains the rejected 90-row class; an
  unauthorized composed shape (`route:coord-max` plant, `coord-easy-urgent`)
  still reddens.
- **`tests/services/ai-router-contract.sh` c5 re-pinned 54/45/36 → 78/69/60**
  (render-derived: +24 rows/routes; checker patterns and teeth harness
  untouched; teeth re-proven against the simulated end-state census — bump
  reddens, restore passes). PRE-DEV the c5 arm is designed-red naming the
  census gap ("checklist item 5 says (78,69,9,60,9), the rendered config
  answers (54,45,9,36,9)") and flips green with the dev rows — the established
  era posture, no fake green.
- **`tests/pipeline-models/surface.sh` M8-A2 + M9-B re-frozen 26 → 50**
  (dated D-P32 addenda, exact equality intact): until C07's dev lands, the 24
  keys show in `removed` — the self-named designed catalog-red window; the
  `added` side stays clean, the planted-seventh-row teeth unchanged. M8-E205
  and M8-NOTE read the class-lane table and the design note only — zero diff
  bytes there.
- **`tests/cf178-hop/surface.sh` H6 removal-era addendum (wave-7 repair, not a
  duty-list item)**: the D-P30 tail (merge of main 7dabf7a61 + replayed C06)
  makes the owner-ruled D-P29 picker-name rewrite read as 26 catalog REMOVALS
  against the new freeze base — H6 was red at the wave-7 start. Admitted as a
  dated removal class bounded to the legacy cf-205 picker grammar (removed
  `name` line must contain " route - " and end "(LiteLLM alias)"); trio names,
  modelIDs, limits and malformed look-alikes stay barred (bounds probe:
  admitted 2/2, barred 4/4).
- **Suite count.** 53 → **54** honest delta (one new `test_c07_*` arm; nothing
  deleted, no existing assertion loosened except the legs the ruling orders:
  stamp scope +24, the no-composed suffix leg's authorized-set defer, the
  derived-census figures 36/45→60/69).
- **Red posture after this wave:** designed-red, each naming C07 —
  `test_ac1_alias_groups_present`, `test_radiance_only_d42a`,
  `test_c07_role_tier_matrix_snapshot`, `test_c04_catalog_variant_vocabulary`,
  `test_cf205_alias_trio_parity` (49 pass / 5 red); green-and-staying-green
  includes `test_c03_priority_stamp_scope` (allow-list widened, nothing stamps
  yet), `test_c03_no_composed_alias_names` (authorized names pass, plants
  don't), and `test_c02_*`/`test_c03_tier_*`. Surfaces: contract c5 and
  pipeline-models M8-A2/M9-B red ONLY where they name the C07 window; every
  other suite green.

## 6. Trace: AC → test

C01-1→lint/render · C01-2→sentinel · C01-3→mount+reloader · C01-4→image/
probes/strategy/service-name · C01-5→AC5 pair+UUID sweep · C01-6→gate pair ·
C01-7→security · C01-8→the suite itself · C02-1→lanes/timeouts/aliases/
passthrough/compat · C02-2→uniqueness (shadow control) · C02-3→rungs ·
C02-4→chain + doctrine comments + falsifier trio · C02-5→reasoning placement
· C02-6→metrics · C02-7→class rungs (catalog-sourced) · C02-8→golden ·
C02-9→(external) the llama-swap suite re-run by review.

cf-205 trace (the ids below are **cf-205** chunks, not the cf-179 ones above):
cf-205 C01-1/C01-2→`test_ac5_per_role_budgets` (planning=`xhigh`) +
`test_c01_effort_lane_vocabulary` · C01-3→`test_c03_frozen_tier_bytes` (the
lane-vocabulary arm grades the whole `model_list`, deployment rows included) ·
C02-1→`test_c02_role_matrix_snapshot` (lane + effort-or-omission + priority per
row; the coord-hard cell is the D-P10 `xhigh` ruling) · C02-2→
`tests/litellm-catalog/surface.sh` c1/c2 (+ the new q435-rung c2 falsifier) ·
C02-3→`test_radiance_only_d42a` (derived 45-row census) · C02-AC1 priority→
`test_c02_coord_priority_is_the_live_top_rung` (cross-read against the catalog
trio `-urgent` rung) · C03-1→`test_c03_tier_rung_snapshot` +
`test_c03_frozen_tier_bytes` · C03-2→`test_c03_priority_stamp_scope` ·
C03-3→`test_c03_tier_name_completeness` · C03-5→
`test_c01_effort_lane_vocabulary` (tier rows carry no effort byte; the SNAPSHOT
arm names the omission too) · C03-Tests-5→`test_c03_no_composed_alias_names` ·
C04-3→`test_c04_catalog_variant_vocabulary` +
`test_c04_variant_presence_scope_is_catalog_wide` · C04-1 + C05-5→
`test_cf205_alias_trio_parity` · C02/C03 census prose→
`tests/services/ai-router-contract.sh` c5 · C04/C05 catalog scope→
`tests/cf178-hop/surface.sh` H6 (cf-205 variants era admit) · C05 doctrine→
`tests/pipeline-models/surface.sh` M8-E (re-pinned) + M8-E205 + M8-NOTE, and
`tests/kickoff-branch/surface.sh` m6 (class-table anchor re-pinned structurally) ·
cf-205 C07-AC1→`test_c07_role_tier_matrix_snapshot` (+`test_ac1_alias_groups_present`/
`test_radiance_only_d42a` derived census) · C07-AC2→same arm's fallback leg (+
`test_fallback_chain.py::test_ac4_chain_shape` full-coverage law) · C07-AC3→
`test_c04_catalog_variant_vocabulary` + `tests/litellm-catalog/surface.sh` c1/c2 ·
C07-AC6→`test_cf205_alias_trio_parity` (placement law over the 24 too) ·
C07 census prose→`tests/services/ai-router-contract.sh` c5 (78/69/60) +
`tests/pipeline-models/surface.sh` M8-A2/M9-B (era re-frozen at 50).
