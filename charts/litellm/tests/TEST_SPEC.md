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
| `airouter_testlib.py` | C01+C02 (+cf-205 era) | render helpers, route-separator derivation (OQ-8), catalog reader (D16 source), pure checkers, live re-probe record; cf-205 adds the grouped `ROUTE_SUFFIXES_*` waves (the authorized alias surface, grouped so a short census names the chunk that owes the rows), the per-lane effort vocabularies (`EFFORT_VOCABULARY`/`EFFORT_LANE_DEFAULT`, RESEARCH R1 §1) and the live lane top rungs (`lane_top_rungs`, read from the catalog trio `-urgent` rung); cf-205 C08 (D-P34/D-P35) adds the `LANE_RENAME`/`LANE_NAMES` pipe-rename SNAPSHOT (the ruled nine old→new pairs with their engine/host pairing — the single home the chain and alias arms derive hop/terminal literals from), the era-tolerant lane classifier `LANE_NAME_RE`/`is_lane_name` (`lane-*` and `lane:*` both match; the pipe inside the regex class is a literal), and the dated IMAGE re-pin 1.113.2→1.113.4 (main renovate d79d18a0f via the wave-8 main sync; release notes verified — none of this suite's pinned surfaces moves, AM-25 precedent); cf-205 C09 (D-P34, 2026-12-13) REWROTE the suffix groups: `ROUTE_ROLES_CF205_V3` × `ROUTE_VARIANTS_CF205_V3` derive the 70-row grammar (`ROUTE_SUFFIXES == ROUTE_SUFFIXES_CF205_V3`), the v1/v2 tuples retired to a dated history comment, and the wave added the `ROUTE_RETIRED_CF205_V3`/`ROUTE_ADDED_CF205_V3` ledgers (16/26) plus the `ROLE_BASE_LANE_CF205_V3`/`route_lane_v3` lane law the chain census derives from; cf-205 C13 (D-P38..D-P43) re-snapped `LANE_RENAME` to the three-slot finals (keys = the eleven C12-close spellings, values = `lane:<model>[-i4r]-<tp>-<window>`), added `LANE_BY_ENGINE`/`lane_name()` (a lane name is always asked BY ENGINE — the wire id is the era-invariant handle), `LANE_NAME_HISTORY` (every retired spelling, banned in one home) and `ROUTE_LEGS_CF205_C13` (leg → pack/engine/host/rung — `route_lane_v3` now answers the LEG, so a backend re-pin moves that one table), and derived `RADIANCE_LANE_BY_HOST`'s two new hosts off the legs: the two vocabulary keys are PACK families and D-P40/D-P42 move backends, never effort bytes |
| `test_render.py` | C01 | AC1 lint+render, AC2 sentinel absence, AC3 dir-mount + reloader, AC4 image/port/probes/strategy + `gpu-litellm` service naming (AM-17 rename era), AC5 master-key secretKeyRef + ExternalSecret shape + no-UUID sweep, AC6 D-8 gate pair, AC7 security context, env-posture + starter master-key floor |
| `test_alias_surface.py` | C02 (+D42a era, +cf-205 C01–C04 + C07 era) | AC1 (≥8 lanes / host set derived from the gpu charts keys / wire ids = catalog / 7200 timeouts / global timeouts), AC3 (rungs vs catalog `limit.context`), AC5 (no `default_reasoning_effort`, effort only in `litellm_params`; OQ-9 budgets planning=xhigh (D-P17) research/explore=medium; code/runner/flash-local carry NO override — D21), AC6 (metrics allow-list + posture), AC7 (class `extra_body.priority` at the catalog trio rungs — read live), radiance-ONLY census `test_radiance_only_d42a` (19 rows: 9 lane-* + 10 route:*, ZERO llama-swap/passthrough rows — D42a retirement, re-plant teeth) + the retired `test_passthrough_group` slot asserting the empty surface, compat aliases + wildcard ban. Every arm has an in-memory planted falsifier. cf-205 era (2026-12-11) adds `test_c01_effort_lane_vocabulary` (every `reasoning_effort` byte in the whole model_list names a word of its lane — lane derived from `api_base`, unprobed lanes reported not graded), the `test_c02_*` role×difficulty SNAPSHOT (lane / effort-or-omission / priority, the coord rows cross-read live against the catalog trio top rung, the coord-hard cell pinning the owner's `xhigh` typo ruling), the `test_c03_*` tier arms (eight new tier rows + the frozen `route:urgent`/`route:low` pair + stamp scope + tier completeness + the no-composed-names guard), `test_c04_*` (client-side `variants` word sets on the 26 new catalog rows only) and `test_cf205_alias_trio_parity` (chart alias == catalog row == pipeline-models doctrine row). `test_radiance_only_d42a`'s census now DERIVES from the lib's suffix groups (60 routes / 69 rows at ticket end) and its message names the chunk that owes any missing group. The C07 wave-7 era (D-P32) adds `ROLE_TIER_MATRIX_SNAPSHOT` + `test_c07_role_tier_matrix_snapshot` (the 24 composed role×tier rows as bytes + their 8 D15 entries), extends `STAMPED_SUFFIXES` by the 24, re-scopes `test_c03_no_composed_alias_names` to defer to the authorized tuple, and grows the parity/variant/placement loops over the new group (see §5ter-C07). C08 era (2026-12-13, D-P34/D-P35) adds `test_c08_lane_rename_snapshot` (the nine pipe renames read as bytes: exact new-name set, ruled engine/host per row — the hops serve on, alias keys intact with the new names as values; unrenamed-`lane-q435` and hop-swap plants redden), moves the census and vocabulary classifiers onto the era-tolerant `A.is_lane_name` (the D42a census COUNT survives the rename), and re-points `check_role_tier_fallbacks`'s D15 target onto the SNAPSHOT terminal `lane:1m` — that leg is designed-red naming C08 until the chain rewrite lands. C09 era (2026-12-13, D-P34/D-P35, §5ter-C09): `ROLE_MATRIX_SNAPSHOT` grows 18→30 (kept cells byte-frozen) and `ROLE_TIER_MATRIX_SNAPSHOT` 24→40 (23 kept + coord-high + 16 new-role legs); `STAMPED_SUFFIXES` becomes the rule `stamp_allowed()` (tier word or coord lineage); `check_frozen_tiers`/`check_tier_names`/`TIER_MATRIX_SNAPSHOT`/`TIER_FROZEN_SNAPSHOT` retire with the standalone rows (slots kept, D42a style), `check_class_rungs` re-anchors the live-rung law on `route:research-urgent`/`route:research-low`, `check_budgets` re-anchors OQ-9 on `route:plan`, and the new `test_c09_keep_remove_add_ledger` grades the 44/16/26 ledger + the retired rows' absence from model_list AND the fallback map with re-planted teeth. C10 era (2026-12-13, D-P34, §5ter-C10): `check_catalog_variants` grades ALL 70 twins (the folded-bases cell C09 delegated is pinned per the chunk's data-mirror law, new stripped-folded-base tooth) and the new `test_c10_catalog_pick_order_and_names` pins the pick block as the owner's ordered name ledger (derived order + `"<Role>[ Tier]"/Hard/Easy` bytes + the D-P29 word bar; five planted controls). C11 era (2026-12-13, D-P34 doctrine rewrite, §5ter-C11): the doctrine legs of `test_cf205_alias_trio_parity` move from the C07 dense-window placement probe to the C11 table laws — `DOCTRINE_DENSE_ANCHOR` retired dated (history name), new `DOCTRINE_FIRST_ROW_ANCHOR` + hosted-ceiling placement (`check_doctrine_placement`: grammar rows strictly above `(hosted)`, in the owner ROUTE_SUFFIXES order), `check_doctrine_live_census` (live table == the 70 grammar rows — the retired-string ban), `check_doctrine_retirements` (all 16 keys with dated 2026-12-13 rows; the runner row keeps the D17 transition law + the `route:coord` recommendation), `check_doctrine_rungs` (rung text vs rendered `extra_body.priority` for every row); seven era-robust plants, sim-proven against the C11 end state. C13 era (2026-12-13, D-P38..D-P43, §5ter-C13): `LANE_HOSTS`/`LANE_ENGINE_IDS` retire into the lib's `ROUTE_LEGS_CF205_C13`; both SNAPSHOTs re-pin all 70 backend cells to the legs; the new `_backend_cell` grades `model` + `api_base` per row; `test_c13_route_backend_census` grades the 40/30/vacated-zero census with three falsifiers; `test_c13_doctrine_lane_law` grades the doctrine lane-law section (eleven three-slot rows vs the rendered rungs, the pipe-spelling ban, the D-P43 hop/terminal sentence, the D-P41 two-author rope sentence); the AC3 teeth scope lane rows by name class and the trio-parity flip-plant reads the rendered served id, so neither is an era pin |
| `test_uniqueness.py` | C02 AC2 | exposed-name uniqueness (model_name ∪ model_group_alias), `cf179-fabricated-shadow` dual-kind control, group-twin control, and a plant that round-trips through a real `helm` render |
| `test_fallback_chain.py` | C02 AC4 (+D36/D41/D42a eras) | pre-call checks / router health flags / tuning keys, chain monotonicity + rung-adjacency + terminal 1048576 + full chat-group coverage + ZERO-passthrough law (D42a: the surface is empty and STAYS empty — re-introduction plants redden), falsifier set (down-rung / flags-off / terminal-chain / routing-flag misplacement / D41 scanner-reappears / D42a passthrough re-introduction synthetic plants), D41 REACTIVE-ONLY law (scanner pair ABSENT from general_settings by design — the probes crashed llama.cpp; routing+cooldown stay in router_settings), router rest, tokenizer & salt stances, and the D15 doctrine/safety-net/terminal comments read from the values SOURCE (toYaml strips comments — the render cannot carry that arm). C08 era (2026-12-13) adds `test_c08_d15_chain_retarget` (rung law by VALUE: every 262k provider hops to `lane:524k`, every 524k provider to the terminal `lane:1m`, 1M rungs entry-free; NO target anywhere names an old `lane-*` row or `route:large-context` — the row survives to C09, chain references to it die here; hop/terminal literals DERIVED from the lib SNAPSHOT; a planted stale `route:large-context` target and an unrenamed `lane-q435` target both redden). C13 era: hop/terminal names resolve through `A.lane_name(ENGINE)`, the banned-target set is the lib's `LANE_NAME_HISTORY` (both retired eras), `SWIFT_TERMINAL_LANES` resolves engine-keyed, and the grammar census reads leg RUNGS — chain membership is retarget-invariant (D-P43) and the 47-entry count stays a derivation, never a hand-list |
| `test_config_golden.py` | C02 AC8 | golden presence (capture recipe in-file, red until C02 completion), normalized-YAML equality with path-level diffing, comparator self-proof; cf-205 C13 resolves the Swift-pair pins through the lib SNAPSHOT by ENGINE, so the pin survives the three-slot rename (designed-red naming C13 until the re-capture lands the finals) |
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

### 5ter-C08: lane pipe renames addendum (2026-12-13, agent-test wave 8, owner rulings D-P34/D-P35)

The third reopen renames ALL nine lane deployment rows to the `lane:<name>` pipe
style with every hop sibling KEPT, and re-targets the D15 `context_window_fallbacks`
chain off the retiring `route:large-context` onto the renamed lane rows
(`.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/chunks/C08.md`).
The test-era moves, in the shipped patterns:

- **The rename SNAPSHOT is the single home.** `airouter_testlib.LANE_RENAME`
  carries the nine ruled triples (old name → new name, engine wire id, api_base
  host — the C08 table byte-for-byte, `lane:1m` naming the q435-TP1 lane per
  D-P35's Q1 answer) and `LANE_NAMES` its old→new projection. The chain arm and
  the alias arms DERIVE their hop/terminal literals from it (the C07-era
  derivation law extended); the SNAPSHOT's backend column self-checks against
  the live catalog trio table, so a stale table reddens as a test fault, never
  as a config chase. If the owner's pipe-boot probe refuses pipes, the ruled
  fallback (hyphen qualifiers, `lane:1m` unchanged) is a one-token sweep of
  this table + `values.yaml` — no third style exists here.
- **Era-tolerant classifiers, unchanged counts.** `LANE_NAME_RE`/`is_lane_name`
  match `lane-*` and `lane:*` alike (the pipe in the regex class is a literal;
  the ruled hyphen fallback keeps the `lane:` prefix, so the classifier covers
  every sanctioned shape). `check_radiance_only` and the C01 vocabulary arm
  read it, so the D42a census (`69 rows = 9 lane + 60 route:*`) and the
  probed-lane teeth hold green across the rename window. `tests/services/ai-router-contract.sh`
  c5 moved the SAME way: census sentence + checker pattern re-pinned `lane-*`
  → `lane:*` (notation only — the C08 era keeps 78/69/9/60/9; C09 moves the
  numbers), its render classifier widened to both prefixes, and checklist item
  9a's live-probe name re-pinned `lane-q27` → `lane:27b` with the dated D-P35
  cite.
- **New arms** `test_c08_lane_rename_snapshot` (lane surface == the ruled nine
  NEW names, each still on its ruled engine id + hop; `model_group_alias` keys
  byte-unchanged with the new names as values; teeth: an unrenamed `lane-q435`
  reference and an engine-hop swap both redden) and `test_c08_d15_chain_retarget`
  (per-rung VALUE law 262k→`lane:524k`, 524k→`lane:1m`, top-rung entries
  refused; a BANNED-target leg: no chain target may name an old `lane-*` row
  or `route:large-context` — the ROW survives to C09, chain references to it
  die in C08; falsifiers planted in copies: stale `route:large-context` target,
  unrenamed `lane-q435` target). `check_role_tier_fallbacks` (C07's 8 composed
  D15 entries) re-points its target onto the SNAPSHOT terminal — the
  route-surface untouched-this-chunk law means the eight `route:dev*/review*`
  sources keep their names, only their target moves.
- **Lane-needle audit outside the chart suite** (chunks/C08.md Tests-4): a
  repo grep for `lane-(flash|q27|q435|long)` lands ZERO group-name needles in
  `tests/cf178-hop/surface.sh`, `tests/litellm-catalog/surface.sh`,
  `tests/pipeline-models/surface.sh` or the remaining ai-router suites — the
  cf178-hop hits are the hop-key `peers.radiance-long-context` and unrelated
  lane-evidence vocabulary; the catalog carries ZERO lane rows (verified
  2026-12-13), so H6's removal-era pins need NO lane-era admit for C08 (the
  D-P34 rename-era admits belong to C10's catalog era, foreign removals stay
  barred with teeth there). The only two test-era needles lived in
  `tests/services/ai-router-contract.sh` and are re-pinned above.
- **Trio censuses UNTOUCHED:** the 27/9 trio census, the route suffix groups,
  the catalog and the loops ride C08 byte-free (route retires and the 70-row
  grammar are C09; the catalog reshape is C10; doctrine is C11).
- **Dated IMAGE re-pin 1.113.2 → 1.113.4** (AM-25 precedent): the wave-8 main
  sync carried main's renovate d79d18a0f (values tag `1.113.4`) into the branch
  base and `test_render` AC4 reds on the stale testlib pin; upstream release
  notes for 1.113.3/1.113.4 verified 2026-12-13 — spend-ledger delivery, FIPS
  images, Bedrock `web_search`, MCP `tools/list` speed — zero movement of the
  prometheus label tables, the Router key validator, the health loop or the
  MCP name law, so `D25_EMITTED`/D36/D41 stay valid patch-series citations. The
  dashboards whitelist header and the D25 wording moved with it (pin-era CURRENT
  claims at all four shipped sites).
- **OWNER LEG (never agent-run): the PIPE BOOT PROBE.** Before the C08 chart
  sync the owner syncs the rendered config to `gpu-litellm` and confirms pod
  Ready + `GET /v1/models` lists the nine `lane:*` pipe names + one synthetic
  request naming `lane:524k` (plan Commands, `values.yaml` block comment
  carries the dated LOUD note). `|` in `model_name` is UNPROBED at LiteLLM
  (RESEARCH silent; even the cf-179 colon was probe-gated). On refusal the
  ruled fallback is the hyphen-qualifier lane form — one-token sweep of the
  SNAPSHOT + values, no third style. This gates DEPLOYMENT, not these bytes.
- **Suite count.** 54 → **56** honest delta (two new `test_c08_*` arms;
  nothing deleted, no assertion loosened — the census-classifier widening is
  the sanctioned two-era notation law, the C07 fallback-leg re-point is the
  ruling's own move).
- **Red posture after this wave:** designed-red, each naming C08 —
  `test_c08_lane_rename_snapshot`, `test_c08_d15_chain_retarget`, and
  `test_c07_role_tier_matrix_snapshot` (re-opened by its retargeted D15 leg;
  its matrix leg stays green — C07 shipped). Everything else green: pytest
  53 pass / 3 C08-named reds; c5 holds its 78/69/9/60/9 green across the era;
  `test_radiance_only_d42a`, the compat/uniqueness/label arms and the surface
  suites unchanged. Documented pre-existing, unrelated: pipeline-models M8-B
  ctx needle, t17, c26, dispatcher y1.

### 5ter-C09: route-grammar restructure addendum (2026-12-13, agent-test wave 9, owner rulings D-P34/D-P35/D-P36)

The third reopen's route directive rewrites the alias surface to EXACTLY the
70-row grammar — 10 bases {coord, explore, research, plan, test, code, dev,
review, deploy, debug} × 7 keys {base, -low, -high, -urgent, -interactive,
-hard, -easy}: 44 rows kept byte-identical, 16 retired (legacy seven incl.
`route:large-context` AFTER the C08 chain re-point made it unreferenced, the
eight standalone tiers, `route:coord-normal`), 26 added (`route:coord-high` +
the four new-role legs; base bytes from the legacy rows per D-P35 Q2 —
plan←planning lc/`xhigh`, explore/research lc/`medium`, code lc/OMIT; easy
q435/`high`, hard lc/`xhigh`, tiers copy the base effort byte)
(`.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/chunks/C09.md`).
The test-era moves, in the shipped patterns:

- **Grammar tuples, derived.** `airouter_testlib` now carries
  `ROUTE_ROLES_CF205_V3 × ROUTE_VARIANTS_CF205_V3 → ROUTE_SUFFIXES` (70); the
  v1/v2 tuples retired to a dated history comment; the retirement/addition
  ledgers (`ROUTE_RETIRED_CF205_V3` 16 / `ROUTE_ADDED_CF205_V3` 26) and the
  lane law (`ROLE_BASE_LANE_CF205_V3`, `route_lane_v3`) are the single home the
  census, matrix and chain arms derive from. Census auto-follows: 60→70 routes,
  69→79 rows (`want_routes = len(ROUTE_SUFFIXES)`; D42a prose re-stringed).
- **SNAPSHOT growth, kept cells frozen.** `ROLE_MATRIX_SNAPSHOT` 18→30 (the 12
  new-role base/easy/hard cells), `ROLE_TIER_MATRIX_SNAPSHOT` 24→40 (23 kept +
  `coord-high` + the 16 new-role tier legs, tiers copying the base effort byte
  — code tiers OMIT it). `test_c09_keep_remove_add_ledger` (new) grades the
  44/16/26 arithmetic, the table-vs-grammar-vs-lane-law agreement, and the 16
  retired keys' absence from model_list AND `context_window_fallbacks`, with
  re-planted-row/re-planted-chain-source teeth (victim `coord-normal`, absent
  in both windows so the teeth discriminate pre- AND post-dev) and a
  stranger-row control proving the ledger is keyed, not blanket.
- **Standalone-tier retirement.** `TIER_MATRIX_SNAPSHOT`,
  `TIER_FROZEN_SNAPSHOT`, `check_frozen_tiers`, `check_tier_names` retire with
  their rows (D-P34 removes standalone urgency addressing); the three
  `test_c03_tier_*`/`test_c03_frozen_*` slots stay addressable (test_passthrough_group
  precedent) guarding the lib-consistency law (ten standalone names ⇒ ledger,
  never grammar) with fabricated-surface teeth. The rung law survives in the 40-cell
  composed matrix (live-rung cross-read) and the class-lane doctrine table (C11).
- **Era re-anchors on surviving bytes.** `check_stamp_scope` → the RULE
  `stamp_allowed(suffix)` (tier word or coord lineage; future owner combo play
  follows it without a test edit; retired rows exempt HERE so one missing byte
  keeps one owner-red). `check_budgets`/`test_ac5` re-anchor OQ-9 on
  `route:plan` (the planning successor), `check_class_rungs`/`test_ac7` move
  the live-rung law to `route:research-urgent`/`route:research-low`, the
  ac1/ac3/ac5 teeth victims became value-derived (a removed key cannot grade
  a removal control), and `test_c03_no_composed_alias_names` now bars every
  `*-normal` name (coord-normal's return is a tooth) with all 70 two-segment
  names authorized.
- **Variants/parity windows.** `check_catalog_variants` grades the 67 grammar
  rows (the three folded bases `research`/`explore`/`code` are neither required
  nor barred variants — their C10 disposition is chunks/C10.md's own cell);
  `test_cf205_alias_trio_parity` iterates all 70 and its messages name the
  phase: chart-absent → C09 (via `_owed_by`), catalog-twin-absent → **C10
  window**, doctrine-row-absent → **C11 window**. The trio census 27/9, the
  loop freezes and the D15 rung law are untouched (the C08 chain arm
  auto-follows the new lc rows; the new `test_c09_chain_grammar_census` grades
  the grammar-derived source set: 40 lc route sources + 8 lane sources = 48
  entries, 30 q435 rows terminal-refused, zero retired sources — count DERIVED
  from `route_lane_v3` + rendered lane rungs, stale-`route:large-context`
  source and dropped-`route:plan`-entry falsifiers proven).
- **Census re-pins.** `tests/services/ai-router-contract.sh` c5 prose re-pinned
  78/69/9/60/9 → **88/79/9/70/9** (checklist item 5 + the live5 receipt;
  derived by the established c5census method, re-proven green against the
  simulated C09 end state — the full restructure generated by the ledgers:
  16 rows + 9 chain sources out, 26 rows + 21 chain entries in), its fail line
  self-naming the C09 window; checklist items 6/9b/11/12 re-pointed off the
  retired `route:planning`/`route:large-context` (onto `route:plan` and
  `route:coord` for the q435-vocabulary probe), item 11's stale `(high)` paren-
  thesis corrected to the D-P17 `xhigh` byte. `tests/litellm-catalog/surface.sh`
  gained the C09→C10 window classifier (`window_suffix`: CAT-BOGUS/CAT-INCOMPLETE
  and the c2 no-surface leg self-label DESIGNED-RED naming C10 for ledger keys;
  strangers keep the bare drift reading — the planted-`route:bogus` tooth stays
  real). `tests/pipeline-models/surface.sh`: M8-A2/M9-B stay at the 50-catalog
  era (the catalog moves in C10) and M8-E205 at the pre-C11 table — verified
  green with ZERO edits (M8's only red is the documented pre-existing M8-B ctx
  needle; M9 green standalone).
- **Dashboards (D-P36).** The C09 dev scope includes the
  `services/monitoring/prod/dashboards/litellm.json` chain_view panel-text
  retarget onto the `lane:*` pipe names; the re-read of
  `tests/services/litellm-dashboards.sh` c1–c5 confirms NO arm needles panel
  description text (the suite grades delivery/whitelist/preservation shapes
  only), so no test pin moves — the retarget is ungraded display-only bytes by
  design, exactly what D-P36 recorded.
- **Suite count.** 56 → **58** honest delta (two new `test_c09_*` arms; nothing
  deleted — the retired tier arms became dated absence/consistency guards, and
  the legs that moved are the rulings' own: census 70/79, stamp scope → rule,
  the OQ-9/class-rung re-anchors, the value-derived teeth).
- **Red posture after this wave (pre-dev, at chunk base):** designed-red
  naming C09 — `test_ac1_alias_groups_present`, `test_radiance_only_d42a`,
  `test_ac5_per_role_budgets`, `test_ac7_class_priority_rungs`,
  `test_c02_role_matrix_snapshot`, `test_c07_role_tier_matrix_snapshot`,
  `test_c04_catalog_variant_vocabulary`, `test_cf205_alias_trio_parity`,
  `test_c09_keep_remove_add_ledger`, `test_c09_chain_grammar_census`, plus the
  contract-suite c5 census leg and c4 (which delegates to
  `test_fallback_chain.py` and inherits that designed-red). Green: the other 48
  pytest arms (incl. the
  retired-slot guards, the stamp-rule arm, the C08 lane/chain arms) and every
  surface suite except the documented pre-existing (M8-B, t17, c26, y1).
  At the C09 bytes the battery flips to: trio-parity + variant-vocabulary red
  naming the **C10** (catalog) and **C11** (doctrine) windows and the golden
  re-capture riding dev's own commit; simulated end state proven 55/3 exactly
  that shape (c5 and the catalog window-labels re-verified against the sim).
  The C09→C10 catalog c1/c2 window self-labels C10; nothing else reddens.

### 5ter-C10: catalog-picks restructure addendum (2026-12-13, agent-test wave 10, owner rulings D-P34/D-P35)

The third reopen's catalog directive moves the `gpu-ai` catalog to EXACTLY the
70 route picks (60 → 70: 16 retired picks leave, 44 keep with rename/re-order,
26 twins join) in the owner's role order × variant order, names
`"<Role>"`/`"<Role> [Tier]"`/`"<Role> Hard|Easy"`, data points mirroring the
rendered rows (`modelID == key`, lane-rung `limit.context`, lane-word
`variants`); the 110 raw llama-swap picks stay BYTE-UNTOUCHED (D-P35 Q3 keep —
removal is T1 territory). `.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/chunks/C10.md`.
The test-era moves, in the shipped patterns:

- **Catalog suite: zero edits, auto-follow verified.** `tests/litellm-catalog/surface.sh`
  c1/c2 grade the SET and RUNGS against the render, so the C09→C10 window closes
  by itself at the dev bytes; proven against the simulated end-state catalog
  (c1 `c1-ok 70 rows`, c2 ok, `--keep-going` matrix all-PASS, tree restored
  byte-clean). c3's raw census legs (27/9 trios + 24 vision + whisper) stay
  pinned and untouched — that IS the D-P35 keep law's catalog-side tooth. No
  prose route-count strings exist in the suite (c1 prints the derived count).
- **Name/order ledger, graded data.** `test_c10_catalog_pick_order_and_names`
  (new) pins the pick block as the owner's ORDERED name ledger: the route picks
  in file order must equal the derived 70 (roles `ROUTE_ROLES_CF205_V3` ×
  variants base,-low,-high,-urgent,-interactive,-hard,-easy) with byte-exact
  scheme names, plus the D-P29 word bar restated for the bracketed scheme (no
  lane/model/effort/LiteLLM text). Set drift and pure ordering drift report
  apart; teeth: block swap, lowercase tail (`Coord easy`), unbracketed tier,
  lane-word name and a re-added `route:planning` all redden the same checker.
- **The C09-delegated variants cell is PINNED.** `check_catalog_variants` now
  grades ALL 70 twins (chunks/C10.md Goal's data-mirror law: the folded bases
  `route:research/explore/code` carry their lane word set like every other
  pick); a new stripped-folded-base tooth proves the cell bites.
  `test_c04_variant_presence_scope_is_catalog_wide` keeps the key off every
  raw pick (the raw-side absence half).
- **H6 rename-era admit (the first removal era).** `tests/cf178-hop/surface.sh`
  gained the dated cf-205 C10 D-P34 era as the `$TMP/d34_era.py` module: KEYED,
  not blanket — removed route keys must be exactly the named 16, the head route
  set exactly the 70-pick grammar, and every raw pick byte-equal to the base at
  the 110 census (D-P35 Q3); churned lines must ride the cf-205 route-block
  grammar. The era's teeth run ALWAYS (not only once a delta exists): the
  fabricated end state passes and six plants refuse (deleted raw trio row, moved
  trio rung, reworded raw name, re-added retirement, half-applied retirement,
  foreign route row). The older removal classes (E1 comments, E2 cap pair, D-P29
  picker-name lines) survive untouched.
- **Era re-freeze 50 → 70.** `tests/pipeline-models/surface.sh` M8-A2 (JS) and
  M9-B (python) re-freeze the cf-205 catalog era at the post-C10 base: the
  50-row set is dated history, the base drops the named 16 and gains the named
  26 (70 route picks over the raw 110). M8-A2 additionally grades the
  era-transition ledger (−16/+26/70 arithmetic over the two frozen lists —
  green independent of dev) and grew the removal-side tooth (a planted foreign
  removal refuses). Both legs self-label the DESIGNED C10 window (16 still live
  + 26 owed reads as the plan order; foreign keys stay plain drift) and flip
  green at the dev bytes — sim-proven.
- **c5 needs nothing.** The contract c5 census is RENDER-derived and C10 moves
  no render byte (catalog-side chunk): 88/79/9/70/9 stays green untouched —
  verified; its fail line's stale "C09 window" phrase was re-stringed to the
  post-cad821a1d truth (a census mismatch now is always drift).
- **Suite count.** 58 → **59** honest delta (one new `test_c10_*` arm; nothing
  deleted — the variant checker only widened to the cell C09 delegated).
- **Red posture after this wave (pre-dev, at chunk base):** designed-red naming
  C10 — pytest `test_c04_catalog_variant_vocabulary` (26 twins + 3 folded-base
  variants), `test_c10_catalog_pick_order_and_names`,
  `test_cf205_alias_trio_parity` (catalog leg C10 + doctrine leg C11), the
  catalog-suite c1/c2 window (and the contract c3 delegation), M8-A2/M9-B's
  window-labelled delta, and the contract full run via c3→c1. Green: the other
  56 pytest arms, H6 (era teeth self-proven, add-only legs intact), M8-E/E205
  and the class-table legs, c5, the trio suite, pipeline-models bare. At the
  C10 bytes everything above flips green EXCEPT `test_cf205_alias_trio_parity`,
  whose doctrine-row leg self-labels the C11 window (70 grammar doctrine rows
  land with C11); M8's remaining stop is the documented PRE-EXISTING M8-B ctx
  needle (re-proven across four refs, not cf-205). Simulated end state proven
  58/1 exactly that shape (tree restored byte-clean).


### 5ter-C11: doctrine-rewrite addendum (2026-12-13, agent-test wave 11, owner rulings D-P34/D-P35/D-P36)

The third reopen's sixth directive rewrites the `pipeline-models` doctrine to the
70-row grammar (raw served ids, lane law, dated retirements, composed class-tier
addressing). `.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/chunks/C11.md`.
The doctrine file is the THIRD surface of the trio rule, so every C11 test move
lives in the arms that already read it — none of them touches the file itself
(source or mirror): the rewrite is dev's, the law of what it must satisfy is this
act's. The expected end state was SIMULATED (a copy under `/tmp/opencode/cf205-c11-sim/`
built to the chunk's row template, 70 unique live-shaped rows + the 16-row dated
retirement ledger) and every changed checker was proven GREEN on the sim, RED on
the current file (self-labelling C11), and BITE-able by its plants in both
eras; the real `.rulesync/skills/pipeline-models/SKILL.md` was never touched.

- **`test_cf205_alias_trio_parity` doctrine legs (the designed-red set).** The
  per-row loop (chart==catalog==doctrine, raw served id byte equality, the
  `gpu-ai/route:` flip ban) already iterated the 70 — its 28 zero-row errors are
  the C11 window and close at the dev bytes. The C11 act ADDS four legs to the
  same arm (one red, not five): `check_doctrine_placement` re-anchored to the
  post-dense-local table (grammar rows strictly ABOVE `(hosted)`, the table
  opens with the owner-order head `route:coord`, rows follow the derived
  ROUTE_SUFFIXES order — owner order is chunks/C11.md Tasks-1, so the pre-C11
  coord-easy-first table reads red on the order leg until the rewrite re-cuts
  the block); `check_doctrine_live_census` (AC1 "zero retired-key rows in the
  live table" — today's 16 retired-shape rows are the red, naming C11);
  `check_doctrine_retirements` (AC1 "retirements recorded dated": exactly one
  `2026-12-13` retirement row per ROUTE_RETIRED_CF205_V3 key — 16 — via the
  route:fn `| \`route:fn\` (retired …) |` row shape, which DOCTRINE_ROW
  deliberately cannot parse; the runner row additionally carries the D17
  effective-at-transition law and the recorded T1-successor recommendation
  `route:coord`, chunk Tasks-2); `check_doctrine_rungs` (AC4: a rung number in
  a row must equal that row's rendered `extra_body.priority`, and every
  stamped row must name its rung — the leg holds green in BOTH eras, graded
  against the live render, never recalled). Teeth: flipped-row plant (existing),
  below-hosted misfile, adjacent-pair order swap, re-added `route:planning`
  live row, fabricated-clean ledger + dropped row + re-dated row, and a
  `rung 2→9` text plant — 8 controls, all proven to bite on the sim and on
  the current file.
- **The `DOCTRINE_*` anchors.** `DOCTRINE_HOSTED_ANCHOR` stays the ceiling;
  `DOCTRINE_FIRST_ROW_ANCHOR = "| \`route:coord\` |"` is the new owner-order
  head; `DOCTRINE_DENSE_ANCHOR` retires WITH the row it named (kept as a dated
  history name in the constant comment). The window re-measurement the chunk's
  AC owes lives in tests/pipeline-models M1's arm comment (§8 there): the old
  `dense`↔`openrouter/qwen/qwen3.8-27b` pair spans 594 today and 4647 on the
  sim — the adjacency is gone BY RULING, and placement is graded here instead.
- **cf179 c3 era re-pin (tests/cf179-router-doctrine/surface.sh).** The
  existence tuple reads the planning lineage era-tolerantly (`route:plan` if
  the table has it, else `route:planning` — same served-lane law both eras) and
  keeps the keys the rewrite keeps (code, coord, coord-hard, dev); the D17
  runner law moved from the live row to the dated retirement row and is graded
  in both shapes (transition law + `route:coord` word). The `→ fail loud` byte
  its teeth sed anchors on VERIFIED present on every long-context grammar row
  of the sim (the AC2 requirement), and the sed plant lands (40 rows flip, the
  checker reds). c1/c2/c4 untouched; loop-file shas frozen and verified green.
- **Scope guards, per the chunk.** `pipeline-kickoff` and `boards` are OUT of
  directive 6: M2/M5's alias needles (`route:flash-local`, `route:dense-local`)
  hit THOSE files and stay green untouched (the C11 rewrite moves no byte
  there) — the NEEDS_INFO branch never fires. cf178-model-routes needs ZERO
  edits: its aliases.py reader line-joins, so the retirement rows (whose
  Retired-id cells carry the served ids, the route:fn pattern the chunk names)
  keep `route:planning`/`route:flash-local` resolving to the served id and R2
  prints `order-ok` on the sim too (verified; R1's id census is unchanged).
  legacy-agent-routes t5, kickoff-branch m6 (anchors + growing row count),
  rulesync-surface c11 (the boards pair) and the gate trio need no new admits:
  `tests/*`, `charts/litellm/*` and the pipeline-models pair are already in the
  admit sets (gate.sh t14 row; verified at 2de6280fe with the stray tarball
  held+restored, sha256 c9b3083552 invariant, t17-only documented).
- **Suite count.** 59 arms, UNCHANGED — this act widens legs inside
  `test_cf205_alias_trio_parity` (the C11 window stays ONE designed-red, its
  message inventory: 28 × "appears 0×" + the 16-key census line + 16 ×
  "want exactly 1 dated row" + the owner-order line, every one naming C11).
- **Red posture after this wave (pre-dev, at chunk base c61f6b129):** pytest
  **58 pass / 1 fail** — the sole red `test_cf205_alias_trio_parity`, doctrine
  legs only (catalog/chart legs satisfied since C10). Shell: everything green
  EXCEPT the M8-only designed-red `M8-E205B` ladder leg (tests/pipeline-models
  §8), which sits behind the documented PRE-EXISTING M8-B ctx needle exactly
  like every cf-205 M-leg since C07 (M8 stops there; E205B's green-on-sim and
  five plants were proven out-of-band against the shipped checker text). At the
  C11 dev bytes + `rulesync generate` the trio closes: chart == catalog ==
  doctrine, 70 each, zero designed-reds left at whole-ticket base (AC3).
- **Dev-shaping notes (test-wave prescriptive choices, flagged for the record):**
  (1) the retirement ledger is graded for ALL 16 retired keys — the chunk's
  Tasks-2 prose names 15 and the grammar law ("no -normal variant") covers
  `route:coord-normal`, whose doctrine row exists today and must leave the live
  table per AC1 — one dated row per key is the uniform reading; (2) the ladder's
  Normal row addresses through the role's BASE row (the chunk's "the base IS
  Normal"), accepted shapes: `route:<role>` template, a concrete base alias, or
  the words "base row"; (3) the composed addressing accepts the `<role>`
  template OR literal role names — `route:<role>-<tier>`; (4) the D20
  unless-another-quant escape and the accepted-502 sentence must survive the
  picker-bullet rewrite on the Dense+Local side (retirement row or rewritten
  bullet — M1 windows measure 22/139 on the sim with the chunk's disposition
  text); (5) `agent-review`'s FINAL-review sentence moves `route:planning` →
  `route:plan` (launch rules; ungraded text, named here so dev does not lose
  the ruling in the rewrite).

### 5ter-C12: serving reconfigs + merged-tree era repair addendum (2026-12-13, agent-test wave 12, owner rulings D-P38..D-P43, AMENDED chunk)

C12 (4th-reopen split: serving-side; the litellm-side sweep is C13) lands the TWO-FACE
reconfigs — `radiance-flash-tp1` 262144→524288 **with a new `RADIANCE_ROPE_SCALING`
yarn:2** (D-P41, the fleet's SECOND rope byte) and `radiance-q435-tp2` 262144→**native
1048576, no rope** (D-P39 "BOTH FACES") — and repairs the two branch-reds the cf-255
merge left behind (chunks/C12.md). D-P43 CLOSES the catalog question: the raw trios
stay at the family figure — serve-side rungs and the client-facing ladder are separate
surfaces, and the tests encode that split explicitly.

- **c5 merge-drift repair (contract, owed regardless):** checklist prose + live5
  sentence moved TOGETHER to the render-derived `{92,81,11,70,11}` (cf-255's Swift pair
  grew 79→81 rows / 9→11 lanes / 9→11 aliases without the prose move). Teeth TWICE:
  the shipped stale-total plant AND a NEW wrong-slot plant (lane digit 11→10) — both
  anchored by digit regexes that skip the checker's own escaped source. The suite is
  all-green at the repair commit; this closed branch-red #1.
- **LANE_RENAME 11-pair re-snap (branch-red #2):** keys = the nine pre-C08 dash names +
  `lane-swift`/`lane-swift-tp2` as cf-255-era IDENTITY rows; values = the CURRENT render
  (nine C08 pipes + the two cf-255 dashes), engine/host columns byte-equal to the C13
  table. The checker's stale leg now exempts identity pairs (an identity key ON the
  surface is the config matching the table, not a missing rename — dated comment); the
  census wording moved nine→eleven (LANE_ROW_COUNT 11 verified, cf-255 shipped it). The
  table header records all three name eras and marks the C13 three-slot names as the
  NEXT pair set; the pipe boot probe stands MOOTED by D-P38 supersession.
  `test_c08_lane_rename_snapshot` went green AT THIS WAVE (a repair, not a designed-red).
- **Serve-run ruling overlay (the AC2 rung law under D-P43):** new lib
  `LANE_RUNG_RULINGS` + `lane_row_rungs()` — the catalog trio map (still the route-row
  source) overlaid for the two reconfigured engines (flash-TP1 524288, q435-TP2 1048576).
  `test_ac3_context_rungs_match_catalog` grades the LANE rows through the overlay, carries
  the C09-era route tooth unchanged, and adds TWO stale-262144 plants (one per reconfigured
  lane, non-vacuous via the sim) + the sim-satisfiability arm. DESIGNED-RED naming C12
  pre-dev (the render still reads 262144), green at dev close. Route rows never resolve
  through the overlay (both C13 retarget legs keep their rungs — 524288→524288,
  1048576→1048576).
- **Chain arms: derive, don't touch.** `check_chain_retarget`/`check_chain_grammar_census`
  read the RENDER's rungs, so at the C12 dev bytes the entry count derives 40 lc-grammar +
  7 below-terminal lane rows = **47** automatically (q435-TP2's 262k source drops,
  flash-TP1 moves to the 524k source group). New engine-keyed falsifier in
  `test_c08_d15_chain_retarget`: an entry naming the q435-TP2 lane and targeting the
  terminal reddens in BOTH windows (wrong-slot while the lane is a 262k source; the stale
  source-entry on a terminal lane once the reconfig lands). Names resolve through the
  SNAPSHOT by ENGINE, so the tooth survives C13's rename without edits.
- **Radiance-era set (the serve-vs-catalog split encoded):** `radiance_testlib` — flash-TP1
  spec/LANE_CONTEXT ctx 524288 + `flash_tp1_profile()` gains the D-P41 ctx digit and the
  ruled `--rope-scaling yarn:2` KEY ADDITION (the D26 TTL idiom, second sanctioned add);
  `Q435_TP2_CTX` SPLITS — 1048576 serve + `Q435_TP2_CATALOG_CTX` 262144 (D-P43) — the pair
  fold row drops `max-model-len` (twins co-render 1M; authored 6→5, the swift-row shape);
  `receipt_gate` — LANE_CONTEXT rows + the RECEIPT_COMMAND_BLOCK spec lines co-move (the
  import-time anti-drift binds them) + the ctx census re-pin FIVE/TWICE/FOUR (green at
  the re-pin, test-surface vs test-surface) + the rope-witness direction note (authors:
  long-context AND flash-TP1); `test_receipt_gate` gains the flash-TP1 NO_ROPE-refuses
  leg (DESIGNED-RED naming C12, honest pre-dev); `test_rope_channel` — flash-TP1 leaf pin
  re-pinned (524288 + rope leaf, D-P41), the absence arm reads the AUTHORED env (the
  witness law), the q435-TP2 catalog arm reads the CATALOG constant; `test_catalog_family`
  NEW_TRIOS q435-TP2 ctx → the catalog constant (catalog arms stay GREEN with zero row
  moves — duty-6 verified); `test_resting_lanes` — the flash-TP1 transcription equality
  carries the digit + the rope add + a third stale-direction tooth (pre-D-P41 262144
  must refuse).
- **Bash era needles:** `tests/services/radiance-relocation.sh` p4 — flash-TP1 gains
  `"ctx": "524288"`, q435-TP2 gains `"ctx": "1048576"` (both dated; the row-less
  family default stands for the rest), plus a NEW stale-CTX plant tooth anchored on the
  planted digit 331776 (non-vacuous in every window; runs once the p4 main arm greens at
  dev close). `tests/notes/radiance-roster.sh` grades claims/pools/binds, NOT ctx —
  verified GREEN with zero edits. The roster NOTE's two rows are prose-only and the
  test-lane permission floor DENIES `.agents/notes/**` — routed to coord/dev as a dated
  rider (nothing grades it; the suite posture is unaffected).
- **H6 (`tests/cf178-hop/surface.sh`):** the six C12-era radiance-suite files enter a
  DATED named-file admit list (the `test_peers_stability.py` precedent extended, never a
  directory exemption; era-list paths existence-checked, every other file still reddens
  both legs). The suite's BASE problem is NOT C12's: at every candidate base some
  cf-255/release-lane drift rides the wrong side (stale local main → `charts/radiance/
  Chart.yaml`; 2de6280fe → cf-255's six radiance-suite files; sync base → the `d34_era`
  ledger's raw-pick constant 110 vs the cf-255-inclusive 116). That base-move + ledger
  repair is chunks/C13.md Tests-6's CLAIMED disposition — enumerated here, untouched.
- **Catalog + doctrine UNTOUCHED:** `.opencode/opencode.jsonc` zero bytes (the raw trios
  stay per D-P43 — no new H6 era class); loops, llama-swap, services/gpu peers zero
  bytes; the trio 27/9 census and M9 ctx legs unchanged.
- **Red posture after this wave (pre-dev, at 73052cdda + this test commit):** litellm
  pytest **61 pass / 1 designed-red** — `test_ac3_context_rungs_match_catalog` naming
  C12 (the former snapshot red is REPAIRED green). `bash tests/services/
  ai-router-contract.sh` ALL GREEN (both branch-reds closed). Radiance pytest: the 15
  documented pre-existing reds (`.github`-retirement paths + renovate curl drift,
  unrelated) PLUS the C12 designed-reds naming chunks/C12.md ACs: generic-shell
  composed-argv + sizing-authority legs × {flash-tp1, q435-tp2}, the two transcribed-
  profile legs, the rope-witness leg, the prose-authority leg (q435-tp2 header still
  claims the family figure — the dev rider must state the native figure and keep the
  superseded six-digit number out of ctx sentences), the all-pairs fold walk (q435 pair),
  and `test_rope_channel[flash-tp1]` — all green at the C12 dev bytes; AC3/AC4 gate there.
  `tests/services/radiance-relocation.sh` p4 is designed-red naming C12 (the two ctx
  cells); roster/litellm-catalog/pipeline-models/cf179/trio green at this wave.


### 5ter-C13: lane-rename + all-70 retarget addendum (2026-12-13, agent-test wave 13, owner rulings D-P38..D-P43)

C13 is the litellm+doctrine face of the 4th reopen: the ELEVEN three-slot lane names
(D-P38..D-P41), the ALL-70 route retarget — 30 rows to the Swift TP2 leg (D-P40), 40 to the
flash TP1 524k leg (D-P42) — and the doctrine rewrite (chunks/C13.md). Both legs keep their
family's RUNG, so the catalog, the census and the chain are retarget-invariant (D-P43) and no
`limit.context` moves. This wave also lands the H6 repair the C12 review routed to it.

- **The SNAPSHOT stays the single home, re-snapped.** `LANE_RENAME`'s keys become the eleven
  C12-close spellings (nine pipes + the cf-255 pair's two dashes), its values the three-slot
  finals; the cf-255 IDENTITY rows retire with the law that names them. `LANE_BY_ENGINE` +
  `lane_name(ENGINE)` make every arm's lookup engine-keyed (a wire id never moves, a name moves
  every era) and `LANE_NAME_HISTORY` is the one home of every retired spelling, so a stale-era
  name reddens two eras after its own rename. `test_c08_lane_rename_snapshot` plants BOTH
  retired spellings (the just-retired pipe form, the pre-C08 dash form) and grades the eleven
  alias VALUES as the finals.
- **Route BACKEND legs (Tests-2/3).** New `ROUTE_LEGS_CF205_C13` (leg → pack, engine, host,
  rung) replaces `LANE_HOSTS`/`LANE_ENGINE_IDS`; `route_lane_v3` answers the LEG, so the grammar
  law itself derives 40 flash-TP1 + 30 Swift-TP2 — cross-graded against the render's own 40/30
  host census, which is how the (E)(1)/(E)(2) enumerations are verified rather than recalled.
  All 70 SNAPSHOT cells re-pin to the legs under a dated owner-directive header (a ruled move,
  not drift); `_backend_cell` grades `model` + `api_base` per row (a one-face retarget reddens);
  `RADIANCE_LANE_BY_HOST` derives its two new hosts off the legs — the vocabulary keys are PACK
  families and D-P40/D-P42 leave every effort/stamp byte untouched.
- **New ledger arm `test_c13_route_backend_census` (AC1).** The census, not only the cells: the
  flash-TP1 leg carries exactly the law-named 40, the Swift-TP2 leg exactly the 30, and ZERO
  rows ride a backend no leg names (the vacated long-context TP2 and q435 lanes, and the
  plain-flash engine the planner's ∅ finding proved empty). Falsifiers: one row left on its
  pre-C13 backend, one row crossed to the other leg, one host-only move.
- **Chain: rung-derived, so the rename moves names and no membership.** `check_chain_retarget`
  and `check_chain_grammar_census` read leg RUNGS and resolve hop/terminal by ENGINE; the banned
  target set is the history tuple; `SWIFT_TERMINAL_LANES` follows the SNAPSHOT; the 47-entry
  count stays a derivation and the terminal law stands (D-P43).
- **Doctrine legs (Tests-5/6).** `test_cf205_alias_trio_parity`'s per-row raw-id leg follows the
  render (the served-id column is its own red until dev lands the doctrine) and its flip-plant
  reads the rendered id instead of a literal. New `test_c13_doctrine_lane_law` grades the
  lane-law section against the SNAPSHOT and the rendered rungs, bans any pipe-era spelling in it,
  requires the hop and terminal names, and requires the dated D-P41 rope sentence counting TWO
  authors — four plants (one-author rope, escaped pipe name, off-render rung, vanished terminal).
  Era-robustness elsewhere: `tests/pipeline-models/surface.sh` M1 reads `route:plan`/`route:code`
  's engine from `charts/litellm/values.yaml` (the ruling it guards is ONE lane for both, not
  which lane); `tests/cf179-router-doctrine/surface.sh` c3 counts rows resolving to ANY raw id
  and builds its flip-plant from the live table; `tests/cf178-model-routes/surface.sh` R2 reads
  `route:code`'s honest id from the chart while the dated retirement records keep theirs.
- **Catalog: zero-diff by law, no conflation anywhere (duty 6).** `tests/litellm-catalog`
  c1/c2 compare a route pick's `limit.context` with the RENDERED ROUTE ROW's
  `max_input_tokens` — never with a lane trio — so the retargeted picks stay CORRECT with zero
  `limit.context` movement (verified: 40 rows at 524288, 30 at 1048576, both before and after
  the move). The raw trios at 262144 are graded by the catalog-side arms (`test_catalog_family`,
  `test_rope_channel._expected_catalog_ctx`, M8/M9 ctx legs), which read the CATALOG and do not
  follow this retarget. `test_ac3_context_rungs_match_catalog` resolves route rows through the
  C12 serve-run overlay — after D-P42 that overlay is no longer lane-row-only — and its
  victims-count pin reads the lane NAME class so the retargets cannot turn it into an era pin.
- **H6 (`tests/cf178-hop/surface.sh`) repaired, GREEN at the sync base.** Three moves: the BASE
  default takes the fork point from `origin/main` when that ref resolves and is not behind local
  `main` (the C12 wave's `charts/radiance/Chart.yaml` complaint was main's own release-lane bump
  2026.12.40→2026.12.41 read against a stale local `main`; at the real fork point fa69a2db9 the
  file is untouched, so no era admit is owed and `CHUNK_BASE` still overrides); the C12-era
  named-file admit grows SIX → NINE (the wave's own `test_c03_generic_shell.py`,
  `test_lane_prose_authority.py`, `test_tp2_variants.py` — the review's minor; still file-by-file,
  never a directory exemption); and the `d34_era` `RAW_PICK_CENSUS` re-pins 110 → 116 — cf-255's
  six raw Swift rows ride the base, the era module's own reader reports 116 at base AND head, and
  the keep law is unchanged. Teeth re-proven on three plants in an isolated worktree: a
  Chart.yaml version bump reddens the moves leg, a non-admitted radiance-suite file reddens it,
  and one raw-pick deletion reddens the ledger with `base/head 116/115`.
- **Red posture after this wave (pre-dev, at 8260eb26b + this test commit).** litellm pytest
  **55 pass / 9 designed-red**, every one self-labelling C13: `test_c08_lane_rename_snapshot`,
  `test_c02_swift_pair_lane_rows_and_aliases`, `test_c02_swift_pair_is_terminal_no_fallback_hop`,
  `test_golden_carries_the_swift_pair` (name side); `test_c02_role_matrix_snapshot`,
  `test_c07_role_tier_matrix_snapshot`, `test_c13_route_backend_census` (backend side);
  `test_c08_d15_chain_retarget` (renamed targets); `test_c13_doctrine_lane_law` (doctrine side).
  Everything else runs green UNAIDED: contract c1/c2/c3/c5/c6 (c4 delegates the two chain reds),
  catalog 9 ok, trio 9 ok, pipeline-models M1..M7 9 ok + M9 + M8 12 ok on the shipped extract-run
  disposition (M8-B stays the documented pre-existing 200000-prose needle), cf179 5 ok, cf178-hop
  17 ok (H6 green), cf178-model-routes 13 ok, roster 5 ok, relocation 8 ok, standalone-agents 12,
  openchamber-project 4, kickoff-branch 7; `rulesync generate --check` clean; radiance pytest at
  its documented 15-failed/482-passed pre-existing baseline and llama-swap 3/527, both untouched
  by this wave. **Sim at the C13 dev bytes** (throwaway worktree carrying this test wave + the
  dev-shaped `values.yaml` renames/retargets + the doctrine rewrite + regen mirror + golden
  CAPTURE ×2 sha-identical): **64 passed / 0 failed**, chain 47 by the rung law, c5 census
  `{92,81,11,70,11}` unchanged (renames and retargets are census-invariant), every suite green —
  the designed set empties on C13's own bytes, with nothing left over naming C14.


## 5quater. AD-296 amendment (2026-12-17, agent-test for `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/`, chunks/C01.md)

- **The review rename**: the `review` base becomes `review-full` IN PLACE
  (owner ruling Q11, dated 2026-12-17) — 11 bases / 77 rows before and after,
  a rename not a growth. `ROUTE_ROLES_CF205_V3` and `ROLE_BASE_LANE_CF205_V3`
  move the key; the seven old keys retire into the new dated ledger
  `ROUTE_RETIRED_AD296_V3` and the seven new ones join as
  `ROUTE_ADDED_AD296_V3` — the cf-259 C03 ledger pattern (the CF205 ledgers
  stay byte-frozen dated history).
- **Ledger arithmetic**: `test_c09_keep_remove_add_ledger` now derives over
  THREE dated added ledgers (26 + 7 + 7; kept 37) and grades the seven
  AD-296 retired keys out of the alias surface AND the fallback map;
  `check_retired_absent` / `_retired_note` read the union of the dated
  retirement ledgers.
- **SNAPSHOTs**: the three `ROLE_MATRIX_SNAPSHOT` review cells and the four
  `ROLE_TIER_MATRIX_SNAPSHOT` tier cells move to `review-full*` (bytes
  unchanged — the rename moves the NAME, not the backend); the d8 twin keys
  follow (`review-full-easy` / `review-full-hard`).
- **Golden**: re-pinned at the rename (seven `model_name` rows + six
  fallback-map keys); `route:review-chunk*` rows stay byte-identical.
- **Image pin**: `IMAGE` re-set 1.113.4 → 1.114.0 to match the shipped
  values.yaml (Renovate b638f04eb; the test pin had drifted — a mechanical
  test-side repair, not a C01 change).
- Red posture: the suite runs designed-red naming the owed rename until C01's
  dev lands values.yaml + the catalog rows (chart + catalog + doctrine +
  golden move in ONE commit, Q11).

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

cf-205 C08 (3rd reopen, D-P34/D-P35): C08-AC1→`test_c08_lane_rename_snapshot`
(nine pipe names + ruled backends + alias keys intact) +
`test_c08_d15_chain_retarget` (rung-VALUE chain map, banned stale targets) +
`test_c07_role_tier_matrix_snapshot`'s retargeted D15 leg; C08-AC3→
`test_ac1_lane_deployments_and_hosts`/`test_ac1_global_timeouts` unchanged
(hosts/engines prove the hops serve on) + `test_radiance_only_d42a` via the
era-tolerant `A.is_lane_name` classifier; C08-Tests-4 (zero outside needles)→
the §5ter-C08 grep record + c5 notation re-pin (`lane-*`→`lane:*`, counts
held); C08-AC5/pipe-boot→TEST_SPEC §5ter-C08 OWNER LEG (never agent-run).

cf-205 C09 (3rd reopen, D-P34/D-P35/D-P36): C09-AC1→`test_c09_keep_remove_add_ledger`
(44/16/26 arithmetic + ledger-vs-grammar + table-vs-lane-law) + the two SNAPSHOT
arms (kept cells frozen, 26 new cells byte-exact) + `test_ac1_alias_groups_present`/
`test_radiance_only_d42a` (derived 70/79 census); C09-AC2→same ledger arm's
chain-source leg + `test_c09_chain_grammar_census` (grammar-derived 40+8=48-entry
census, stale-`route:large-context` falsifier) + the C08 chain arm auto-following
the rung law; C09-AC3→`test_radiance_only_d42a` + trio census untouched (c3
27/9, loops, llama-swap/radiance/services zero — the scope-gate trio's job);
C09-AC4→`test_c03_priority_stamp_scope` via the `stamp_allowed` RULE + the
matrix arms' priority cells; C09-AC5→window self-labels in `_owed_by`/
`check_catalog_variants`/`test_cf205_alias_trio_parity` (C10/C11) and
`tests/litellm-catalog/surface.sh` `window_suffix` (C10); census prose→
`tests/services/ai-router-contract.sh` c5 (88/79/9/70/9, teeth twice);
retirement of standalone addressing→the dated `test_c03_tier_*`/
`test_c03_frozen_tier_bytes` guards; D-P36 panel text→
`tests/services/litellm-dashboards.sh` verified text-blind (no pin; ungraded
display bytes by ruling).

cf-205 C10 (3rd reopen, D-P34/D-P35): C10-AC1→`tests/litellm-catalog/surface.sh`
c1/c2/c4 auto-following the 70-pick render parity (window classifier closes at
dev) + the new `test_c10_catalog_pick_order_and_names` (owner order + bracketed
name law, five planted controls) + `test_c04_catalog_variant_vocabulary` (all 70
twins, folded-base cell pinned, stripped-folded-base tooth); C10-AC2→c3 raw
census legs untouched + the H6 `d34_era` ledger's raw-pick byte-equality at the
110 census (always-run teeth, six plants refused); C10-AC3→
`tests/cf178-hop/surface.sh` H6 (dated D-P34 rename-era admit keyed to the named
16, foreign-deletion teeth proven on fabrics, H1/H2/H7 untouched — hops KEEP);
C10-AC4→`test_cf205_alias_trio_parity` (catalog leg green at dev, doctrine leg
self-labels C11); C10-AC5→`tests/pipeline-models/surface.sh` M8-A2/M9-B era
re-freeze (70-pick base, era-transition ledger −16/+26/70, planted-foreign-
removal tooth) + the contract c5 render-truth re-string; C10-AC6 (raw 110
diff-proof)→H6 ledger + M8-A2/M9-B exact equality from BOTH sides.

cf-205 C11 (3rd reopen, D-P34 doctrine rewrite): C11-AC1→`test_cf205_alias_trio_parity`
(the 70× per-row raw-id byte equality + `check_doctrine_live_census` retired-key ban +
`check_doctrine_retirements` 16 dated rows); C11-AC2→`tests/cf179-router-doctrine/surface.sh`
c3 era re-pin (planning-lineage tolerant key, D17 law on the dated runner row; the
`→ fail loud` teeth byte verified on the long-context grammar rows) +
`tests/cf178-model-routes/surface.sh` R1/R7 verified zero-edit (line-join reader keeps the
served-id law across the retirement rows) + `tests/pipeline-models/surface.sh`
M8-E205B (composed per-role tier addressing, five plants) + M6 pairsync (mirror regen) +
`tests/kickoff-branch/surface.sh` m6 anchors verified; C11-AC3→this suite's full green at
the dev bytes (the sole pre-dev red closes); C11-AC4→`check_doctrine_rungs` (rung text vs
rendered priority) + the placement/order legs + M8-E205 re-verified green on the sim
(five-tier cut unchanged) + M8-NOTE byte-frozen; C11-AC5→the gate trio at 2de6280fe
(rulesync-surface 27 ok / agents-md 14 ok / t17-only), `rulesync generate --check` via M6,
`npx aislop ci --changes`, loops/services/charts zero bytes (scope-gate trio's census).

cf-205 C12 (serving reconfigs + merged-tree repair, D-P38..D-P43): C12-AC2 (two lane rungs
+ chain 47)→`test_ac3_context_rungs_match_catalog` (serve-run ruling overlay + sim +
double stale-262144 plants) + `test_fallback_chain.py` rung-VALUE arms auto-following the
render + the new engine-keyed terminal-entry falsifier; C12-AC3 (branch green restored)→
the c5 re-pin 92/81/11/70/11 with BOTH plants (`tests/services/ai-router-contract.sh`) +
`test_c08_lane_rename_snapshot` on the 11-pair re-snap (identity-pair stale-leg
exemption); C12-AC4 (radiance-era suites)→`charts/radiance/tests` era set
(receipt_gate ctx table+block, testlib ctx/rope/pair-law/profile authorities,
rope-channel/resting-lanes/receipt-gate/tp2-variants legs, relocation p4 ctx cells +
stale-ctx plant) + roster/cf178-hop admit posture per §5ter-C12; C12-AC5 (catalog/
doctrine/peers zero)→catalog ctx arms read the catalog constants with ZERO row moves
(`test_catalog_family` NEW_TRIOS, `test_rope_channel._expected_catalog_ctx`),
`tests/cf178-hop/surface.sh` H6 six dated named-file admits (existence-toothed),
`tests/litellm-catalog/surface.sh` + trio 27/9 verified green untouched.

cf-205 C13 (4th reopen, D-P38..D-P43): C13-AC1 (eleven three-slot lanes, the 70-row retarget,
the 40/30/0/0 backend census)→`test_c08_lane_rename_snapshot` (three-slot re-snap, both
retired-spelling plants, alias VALUES == eleven finals) + `test_c02_role_matrix_snapshot` /
`test_c07_role_tier_matrix_snapshot` (70 backend cells, `_backend_cell` grading model+api_base)
+ `test_c13_route_backend_census` (three falsifiers) + `test_c02_swift_pair_*` /
`test_golden_carries_the_swift_pair` (engine-keyed pins) + `test_c08_d15_chain_retarget` (rung
law, history-banned targets, 47 derived); C13-AC2 (catalog zero-diff)→
`tests/litellm-catalog/surface.sh` c1/c2/c4 green UNAIDED + the H6 `d34_era` ledger with no new
era class (raw census 116) + `test_ac3_context_rungs_match_catalog` resolving route rows through
the serve-run overlay; C13-AC3 (doctrine)→`test_cf205_alias_trio_parity` (70 raw-id cells vs the
render) + `test_c13_doctrine_lane_law` (lane-law section, D-P43 chain sentence, D-P41 rope
sentence, four plants) + M1 (served id read from the chart) + M6 pairsync +
`tests/cf178-model-routes/surface.sh` R2 (live row from the chart, retirement records byte-kept) +
`tests/cf179-router-doctrine/surface.sh` c3 (raw-id census leg + derived plant); C13-AC4 (battery
+ H6 + aislop)→`tests/cf178-hop/surface.sh` (fork-point base, nine dated named-file admits,
`RAW_PICK_CENSUS` 116, three plants re-proven) + contract c5 census-invariance
{92,81,11,70,11} + the §5ter-C13 sim-at-dev-bytes proof (64/0).

### 5ter-cf259: the eleventh-base era (2026-12-14, agent-test census half + dev source half at b2a4d6e17, owner ruling Q12 / DECISIONS D18)

The grammar grows one base: `review-chunk` APPENDS to `ROUTE_ROLES_CF205_V3`
(the doctrine table and the catalog pick block both land it after `debug`, so
the derived owner order keeps them byte-aligned), and every record that says
**70** now reads **77** = 11 bases × 7 keys:

- **Census**: `ROUTE_SUFFIXES` derives 77; the render census moves
  {92,81,11,70,11} → **{99,88,11,77,11}** (11 lane + 77 route + 11 compat
  aliases) — `tests/services/ai-router-contract.sh` c5 re-pinned in the same
  era. The ledger arithmetic derives over BOTH dated ADDED ledgers
  (`ROUTE_ADDED_CF205_V3` 26 keys + the new `ROUTE_ADDED_CF259_V3` seven);
  the cf-205 ledgers stay byte-frozen dated history (the d6 arm grades it).
- **Ledger tuple**: `ROUTE_ADDED_CF259_V3` = the seven `review-chunk*` keys —
  the cf-259 wave's own dated entry; KEPT = 77 − 26 − 7 = 44 (the cf-205
  kept set, byte-unchanged).
- **Chain**: the `-hard` cell rides the 524288 rung, so the rung-VALUE law
  stamps exactly one `context_window_fallbacks` entry for it — the map grows
  **47 → 48**; the six q435 cells at 1048576 stay entry-free (D-P43).
  `test_cf259_d7_review_chunk_chain_isolation` grades the consequence.
- **Lane law**: `ROLE_BASE_LANE_CF205_V3["review-chunk"] = "q435"` (the
  card's "review-easy model" steer is a BACKEND steer); `route_lane_v3` now
  resolves the role as the LONGEST base — `review` is a strict prefix of
  `review-chunk`, and a first-match scan silently rides the review family's
  leg. `_pick_name` resolves the same way (partition("-") crashed on the
  base's own hyphen).
- **SNAPSHOTs**: `ROLE_MATRIX_SNAPSHOT` +3 cells (base/easy on swift-tp2
  effort-less, hard on flash-tp1 `xhigh`), `ROLE_TIER_MATRIX_SNAPSHOT` +4
  (q435 tier cells at the live top rung 2, low at 0). The golden re-captured
  at this commit (the CAPTURE recipe, parsed-YAML equality).
- **Catalog**: the whole-file census moves **186 → 193** (gpu-ai 103 → 110 —
  the seven picks; the trio census and gpu-llama's 83 stay): `M9`'s JS union
  census and `tests/cf178-hop`'s `C15_WHOLE_FILE_TOTAL` re-pinned with the
  era comment. The d8 parity arm keys each new pick's variant word set on its
  OWN LEG's twin (q435 cells ↔ `route:review-easy`, the `-hard` cell ↔ <!-- retired 2026-12-17 (AD-296) -->
  `route:review-hard`) — the same-suffix route:review twins ride the other <!-- retired 2026-12-17 (AD-296) -->
  pack for five of the seven cells. <!-- retired names: renamed 2026-12-17 by AD-296 C01 (Q11); this cf-259-era record stays as dated history -->
