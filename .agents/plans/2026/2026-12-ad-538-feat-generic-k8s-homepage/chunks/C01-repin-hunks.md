# C01 test-path re-pin hunk list (verified byte-for-byte against HEAD 5237e5075)

No pipeline lane can apply these: BOTH agent-dev and standalone dev carry measured `permission.rejected` denies on `charts/**/tests/**`, `containers/**/tests/**`, `tests/**` (agent-test retired AD-504 C04). Owner hand, or a permission fix via agents-sync as its own reviewed change. Commit shape when landed: ONE commit, subject `AD-538: C01 test-path re-pins to app-template 5.5.2`, trailer `Card: AD-538 ad-538-feat-generic-k8s-homepage`.

## charts/ntfy/tests/test_ntfy_surface.py
- L18 comment `5.4.0` -> `5.5.2`; L45 comment; L85 `APP_TEMPLATE_PIN = "5.4.0"` -> `"5.5.2"`; L187 section comment; L192 fn `test_app_template_pin_is_540` -> `test_app_template_pin_is_552`; L234 message `5.0.1 -> 5.4.0` -> `5.4.0 -> 5.5.2`. (dev handoff's "L197 message literal" does not exist — L196-199 is APP_TEMPLATE_PIN-driven; verified.)

## charts/pipecat/tests/test_rework_c05.py
- L1 header `5.0.1 -> 5.4.0` -> `5.0.1 -> 5.5.2`; L25 `TARGET_VERSION` -> `"5.5.2"`; fn renames L56/L71/L88/L105/L112 `*_5_4_0*` -> `*_5_5_2*`; L57 docstring `reads 5.4.0` -> `5.5.2`. L26 `OLD_VERSION = "5.0.1"` STAYS (absence-guards L67/L84 remain true vs the 5.5.2 tree); L4-5 "DESIGNED-RED on the pre-rework tree" is dated history — LEAVE.

## charts/pipecat/tests/test_render.py
- L104 fn `..._5_4_0_bundle` -> `..._5_5_2_bundle`; L106 docstring; L111 literal `"5.4.0"` -> `"5.5.2"`; L112 message.

## charts/wyoming-openai/tests/test_rework_c05.py
- identical shape: L1 header, L25 TARGET_VERSION -> `"5.5.2"`, fns L51/L66/L83/L100/L107 `*_5_4_0*` -> `*_5_5_2*`, L52 docstring; L26 OLD_VERSION stays.

## charts/wyoming-openai/tests/test_render.py
- L119 fn, L120 docstring, L126 literal, L127 message.

## charts/amd-gpu/tests/test_provenance.py
- L4 header comment `app-template 5.0.1 dep` -> `5.5.2`; L48 dep-dict `"version": "5.0.1"` -> `"5.5.2"`; L50 message; L62 lock assertion; L63 message; L65 glob `charts/app-template-5.0.1.tgz` -> `5.5.2.tgz`; L66 message.
- NOTE: `test_chart_yaml_first_party_floors` asserts `version == "1.0.0"` at L40 and fires BEFORE the deps check — pre-existing CI-stamp red; this arm stays red post-re-pin (item-8 set).

## charts/radiance/tests/test_contract.py
- L7 docstring `app-template 5.0.1` -> 5.5.2; L63 dep dict; L65 message; L71-72 docstring; L77 lock assertion; L78 message; L80 glob 5.0.1.tgz -> 5.5.2; L81 message.

## tests/multi-repo/ha-chart.sh
- L388 grep literal + fail message; L392 ok message (verified addition, not in the dev handoff list); L445 regex `5\.0\.1` -> `5\.5\.2` (the actual grep the dev's 446/447 straddle); L446 fail message; L447 ok message.

## tests/multi-repo/mosquitto-chart.sh
- L3 header; L176 grep literal; L177 fail message; L178 ok message; L247 regex `5\.0\.1` -> `5\.5\.2` (dev's "248-249" = the two messages); L248/L249 messages.
- INDEPENDENT pre-existing red: L174 `^version: 1\.0\.0$` law vs mosquitto's CI-minted stamp `2026.12.2` — reddens t2 regardless of re-pins.

## tests/containers/audio-ad-detection.sh
- L6 comment; L68 comment; L1063 regex `5\.0\.1` -> `5\.5\.2` (dev's "1063-1064"); L1064 fail message; L1086 ok message.
- "verified across all 55 charts" = authoring-era count, inert — coord call whether to refresh to 63.

## Out-of-scope literals found (NO action recommended)
- tests/services/gpu-forgejo-runner.sh L285, dev-forgejo-runner.sh L351 — failure-message rationale prose only (arms key on kind-names).
- tests/ad-252-*/fixtures/c24_baseline|c26_baseline/*.yaml — dated capture labels (warpgate c24/c25/c26 identity arms PASS at 5.5.2).

## Post-re-pin residual reds (pre-existing/doctrine classes, attribution)
ntfy image-drift (v2.39.0), amd-gpu stamp + notes-placement x3, radiance x13 (.github-retirement x6, ledger/ad437 arms, designed-reds x2, service-shape t4, ad-534 roster pin), mosquitto t2 stamp, llama-swap 9 (cf141 supervisor-pin + runbook, c15 x2, custom-values radiance-key, evidence family x5 -> below), warpgate placeholder census 39!=33.

## EVIDENCE LEG (charts/llama-swap/tests, 5 bump-caused arms) — three NEEDS_INFO doctrine rulings
1. `evidence/cf143-pre-ticket-strata` — ORACLE, "never re-pin it", frozen history. Bump reddens `test_strata_render_moves_from_pre_ticket_baseline_only_on_the_ruled_leaves` + the engine-sanity leg of `test_c04_strata_budget_catches_planted_drift` (Deployment+Service `helm.sh/chart` label leaves, outside CF160_DEPLOY_BUDGET). Only lawful fix per the arm's own prescription: ruling + budget/legs update + evidence re-pin (new era-directory) in the SAME test wave (cf-160 precedent). -> test-wave card, not mechanical.
2. `evidence/c04-post-ticket-strata` — header permits re-pin under a fresh ruling, BUT the whole-doc capture path folds the cf-160 retirement leaves (requests/limits amd.com/gpu-r9700, requests.memory) into the fixture, erasing the claim-era byte-pin record CF160_POST_EVIDENCE_BUDGET compares against; splitting label-only = forbidden hand-edit of captured evidence. -> test-wave: new era dir (preserves the claim record) OR comparison-helper normalization of the chart-label leaf.
3. `evidence/off-parity/render-default.yaml` — PROVENANCE.md: "Dev NEVER regenerates this file; re-baseline only while the structural arm is green, routed through the test session and re-provenanced in the same commit". Live-vs-fixture delta = label leaves PLUS the pre-existing `unified-vulkan-285 -> 286` image move (chart values L374) outside every allowance; era-4 precedent shows an image move CAN ride a re-baseline when recorded as a shipped chart-values fact — needs a fresh OWNER ruling on the 286 fact first, then a re-provenanced capture. -> owner ruling + test-wave.

Coord posture (DECISIONS 2026-12-30): items 1-5,7 land via owner hand (or a granted lane); the three evidence rulings batch into a dedicated test-wave follow-up so C01 can close on bump+re-pins with the evidence arms riding the follow-up under designed-red attribution on PR #702.

## OWNER LEG RUNBOOK — grant the agent-dev lane test-path edits (owner routing 2026-12-31; chosen over hand-applying the re-pins)

Measured: BOTH the agent-dev lane and the standalone dev lane answer permission.rejected for `edit tests/**`, `edit charts/**/tests/**`, `edit containers/**/tests/**` (agent-test retired AD-504 C04). The re-pin commit below needs a widened lane first.

1. `.rulesync/subagents/agent-dev.md` L13-21: flip the three test-path rows `effect: deny` -> `effect: allow` (keep their position — last-match-wins; the `.agents/plans/*/*` ordering note below them stays true).
2. Leave `dev.md`, `admin.md` (twin law) and `agent-review.md` UNCHANGED — their role contracts keep tests read-only (reviewer never edits validations).
3. Move the matrix reference in the SAME commit: `.rulesync/skills/agents-sync/references/permissions.md` (single prose home for the role x permission matrix).
4. Run `rulesync generate` (the row sits at ask for unattended lanes — this leg is interactive/owner by design); commit sources + generated mirrors together; `rulesync generate --check` green; `bash tests/agent-perms` arms green.
5. Precedent + control: cf-140 C02 "the owner widens the dev lane's grant" (owner ruling 2026-11-25) — same class; its standing review control applies (every review diffs `.rulesync/subagents/**` row changes against the authorizing ruling).
6. Then a word on the WeKan card (AD-538) or this PR — the coordinator relaunches `agent-dev` to land items 1-5,7 as ONE commit (`AD-538: C01 test-path re-pins to app-template 5.5.2`, Card trailer), review-chunk re-runs the moved suites, C01 closes. Evidence arms: NO ACTION per owner 2026-12-31 — they ride as owner-attributed designed-reds.

## C03 additions (same owner-leg commit, from chunk C03 dev hand-back 482959275)
- `tests/services/llama-cutover.sh` L132-133: DROP the `redirect_uri=https://llama...` preservation grep (the C03 hygiene leg removed llama's inert ssoRedirectPath; cf-160 law superseded by plan ruling + owner Q — arm FAILS as designed until re-pinned).
- `tests/services/ai-router-trio.sh` L84: `PRE_PL_LLAMA_BLOCK_SHA := 97bce1c6c255025e53430c0ca446a5b48c1a110dec8934ead6be981778cbf7ad` (recomputed via the test's own extractor post-hygiene; arm FAILS as designed until re-pinned). c1 arm's census drift is PRE-EXISTING — not part of this leg.
Land these in the SAME re-pin commit as items 1-5,7.

## Second vestige class found by C03 (NOT touched, close-out decision)
- `charts/traefik/values.yaml` `rewrite-password-with-char-req` — no hub-side Middleware referrer (the rewritebody consumer sits on proxy-remote/zerotrust under its own `rewrite-body` declaration): follow-up hygiene leg or explicit keep.
- `charts/traefik-zerotrust/Chart.yaml` — same stale `appVersion: 2.11.10` class the C03 fix corrected on charts/traefik.
