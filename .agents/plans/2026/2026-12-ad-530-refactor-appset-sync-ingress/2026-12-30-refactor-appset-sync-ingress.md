# PLAN: Single-pass ApplicationSet values propagation (sync-pass reduction)
feature: 2026/2026-12-ad-530-refactor-appset-sync-ingress
card: `CARD.yaml` (board run — KS8cEgBt3khFryrEM, AD-530). Snapshot, not a freeze; schema home is the wekan-mcp skill's CARD.yaml section.
replan: 2026-12-30 — recast per owner batch-round rulings H1–H5 (DECISIONS.md tail); the original ingress-bearing scope is history, D3–D10 remain frozen evidence for **AD-531** (follow-up card, ingress approach owner-decided there — no ingress work is planned here).
replan-2: 2027-01-01 — owner directive (H13) EXTENDS the closed pilot: `gpu` + `grow` join the canonical de-inline group (dev+gpu+grow trio; **AD-542** narrows 10→8 legacy categories). New chunk C07, grounded by EXPLORE Scout D (repo element-read census D.1, live coverage proofs D.2–D.4, suite inventory D.5, docs sites D.6). C01/C02/C06 stay DONE at their approved commits; nothing re-opened.

## Goal
Make one ArgoCD sync fire land a custom-values/service-values change end to end: delete the whole-values blob inlined into the category appset — the source of the root Application's self-update cycle and the same-revision second sync (EXPLORE B.2) — and turn the fan-out's fixed settle into an event-grounded poll (refresh-annotation ack + ownerRef roster equality + two-stable-reads, RESEARCH R1), so `--passes 1` becomes a proven per-fire mode behind the current `--passes 3` default (D14/H2). Per H12 the de-inline shipped dev-only; per H13 (2027-01-01) C07 extends the canonical group to gpu+grow, with the remaining eight riding AD-542.

## Out of scope
- ALL ingress work — cut by owner ruling H1; AD-531 carries it with the frozen base (C.1 fork table, C.6 gotchas, D3–D6/D10). C03/C04/C05 chunk files stand as DROPPED history.
- The EIGHT categories that stay on the legacy inline after this extension — gpu-ai, home, infra, media, monitoring, proxy-backup, proxy-local, proxy-remote — ride **AD-542** (was "the 10 legacy categories"; H13 pulls gpu+grow forward into C07, so AD-542's card title/note narrows by two, ledger update in C07). No C07 work on those copies (they stay byte-exact to BLOB_BASE).
- Any live-cluster mutation: the ticket is repo-side + owner-executed read-backs only. The gpu/grow de-inline IS an owner-directed prod-cluster change (H13), but agents never sync/mutate — ArgoCD applies the merged template; the C07 AC7 reads back live state read-only via readonly-{gpu,grow}-kubernetes.
- Flipping the fleet default `--passes 3 → 1`: ships as the flag's proven mode; the flip is the owner's sign-off leg (H2/D14; R1 impl #4 — no 3.6 signal makes a single pass provably enough).
- Enabling automated sync anywhere (`services.*.selfHeal` stays false, cf-139 OQ1 — H4: acceptance = one human/CI root sync + one polled child sweep; re-confirmed on gpu/grow live, D.2/D.3 no-automated).
- Chart version bumps (CI lane), `personal`/`backups` published appsets, progressive syncs (rejected, citation-backed: Beta + races + auto-sync collision, R1 §Q3), sync waves (rejected: never cross Application boundaries, R1 §Q2/#12444/#27917), Gateway API consolidation.
- Root-cause work on upstream bugs (#30848 stale-tree etc.) — the poll design is built around them; they are catalogued as a rollout-checklist note (C06).
- Fixing grow's dead `$valuesKey`/`alias` block (L35-38) or the C.6.3 latent-bug roster in the frozen copies (D5 bars in-flight fixes; AD-542 catalogue).

## Design summary (full rationale in DECISIONS.md D1–D2, D7, D11–D19 + H1–H5, H12–H13)
0. **Pilot→trio phasing (H12, then H13).** H12 shipped the de-inline for DEV ONLY with the
   other ten byte-exact on the legacy inline — a deliberate, leg1-pinned fork. H13
   (2027-01-01) folds gpu+grow into the canonical group as this run's extension; the eight
   that remain (gpu-ai, home, infra, media, monitoring, proxy-backup, proxy-local,
   proxy-remote) ride AD-542. Scout D proved both new members are blind-de-inlinable — one
   `.values` read each (the merge legs), no home-class `dig "subDomain"` carve-out needed
   (D.0.1/D.1) — and that the blob is live-redundant on both prod clusters (D.4). C02's
   poll stays fleet-wide and unchanged (H12(b)); gpu/grow simply stop needing the
   self-rewrite passes, and the fan-out's no-early-exit design still counts the trailing
   passes (see C07's D18 oracle note — "triples absent" is a `--passes 1` proof-fire
   statement, not a default-path one).
1. **C01 de-inline**: the list element `values: {{ index $ "Values" | default dict | toJson }}` (A.1) is what the appset controller bakes into the ROOT Application's own source-4 `valuesObject` after every root sync — forcing the second root sync on the same revision (B.2's identical-revision pairs, generation 35056 churn). Git values already reach both root sources via `valueFiles` (service values + customValuesUrls, A.2), so the blob is redundant input; deleting it makes the regenerated root spec equal the applied one — the cycle dies at the source. Child apps are unchanged by design (their per-app slices come from the untouched base appset-charts).
2. **C02 deterministic convergence, R1-shaped** (D12): after the root sync, PATCH `argocd.argoproj.io/application-set-refresh: "true"` onto the cluster's appsets — its removal by the controller is the built-in completion ack (cache-bypassing trigger, R1 impl #2); meanwhile poll child ground truth by listing Applications via ownerReference→appset and comparing to the expected roster from the checked-out `services/<cat>/prod/values.yaml` `charts:` map (enabled-aware); require two consecutive equal roster reads (#30473 transient-prune guard, R1 impl #4); conditions are error gates only; bounded-settle fallback preserved. PATCH rights on the fan-out credential are unprovable from agent tiers (B.5) → in-script capability detection: on 403 the run continues roster-equality-only and logs `ack=unavailable` — a designed passing lane, not a degradation.
3. **Q2/H2 flag posture**: `scripts/argocd-fanout.py` gains the poll + full `--passes 1` semantics; the push-path workflow call sites STAY `--passes 3`; the manual-dispatch leg gains a `passes` input (default 3) so `--passes 1` is provable per fire. The flip of the default is a one-line owner sign-off leg runbooked in C06.

## Commands
(`export PATH="$HOME/.local/bin:$PATH"` — helm recipe; scratch-copy + `helm dependency update` for dep-carrying charts, tests/base-appset-revision pattern.)

- test: `bash tests/appset-single-pass/child-parity.sh` (new in C01; three-canonical rework in C07 per EXPLORE D.5: group vars L107, leg1 group tables/needles, leg3 `is_canonical`, leg6 `(01|07)` subject pattern + three-copy line table + `AD-532`→`AD-542` header)
- test: `bash tests/services/gpu-forgejo-runner.sh` (C07 same-commit g6 carrier: `GPU_SENT_BASELINE` 1→0 with the gpu de-inline, per the suite's own law L19/L77/L679; g6b :700-701 wording)
- test: `bash tests/services/gpu-coder-sso.sh` + `bash tests/services/gpu-hw-metrics.sh` (C07: comment-only updates L320-324 / L76-79; assertions must stay green — they hold in both H12 groups)
- test: `bash tests/notes/argocd-fanout-runbook.sh` (C07: lands the C06-r2 R-R7 fence `SCOPE_ALLOWED` widening now that `.rulesync/`/`AGENTS.md`/`skills/` genuinely move)
- test: `bash tests/argocd-fanout/behavior.sh` (re-homed in C02: poll legs, capability-detect lane, roster-equality + two-stable-reads mocked; five-globals roster byte-pins; import-set budget; NOT touched by C07 — D.6/C02 ships fleet-wide already)
- test: `bash tests/argocd-fanout/disposal.sh` (sentinel↔UUID sweep stays green)
- test: `bash tests/base-appset-revision/surface.sh` (revision: mechanism the untouched children ride — must stay green)
- test: `bash tests/renovate/services-values-pins.sh` + `bash tests/services/proxy-local-blackbox-exporter.sh` (pin suites from the re-home list; byte-identity legs move to the new shape in C01)
- test: `bash tests/services/forgejo-push-argocd.sh` (workflow-text legs — re-homed in C02 for the `passes` input + unchanged push-path default)
- lint: `python3 -m py_compile scripts/argocd-fanout.py`
- render: `helm template` per touched category umbrella (scratch, dep-updated, `--set domain=test.example.com --set clusterName=test`) pre/post vs `origin/main` — the C01 parity harness asserts the appset output shape change is ONLY the removed blob; child renders byte-identical (C07 extends the pilot-parity wording to gpu/grow, D.5.5)
- docs: `rulesync generate --check` green (C07 docs sweep is `.rulesync/` sources + regenerated `AGENTS.md` in the same commit — repo law)
- grep: `grep -rln 'index \$ "Values"' services/*/prod/templates/appset.yaml` => exactly the 8 AD-542 cats after C07 (dev/gpu/grow zero); pre-C07 => 10, dev only zero (C01 H12 pilot); `grep -c 'baseChartVersion' services/*/prod/templates/appset.yaml` => 11 (renovate pins intact, C07 preserves gpu L33-35 / grow L20-22 pin trios with values = post-#713 `2026.12.20`); `grep -n 'passes 3' .forgejo/workflows/push-argocd.yaml` => still the push-path default (flip deferred); no stale `TEN`/`DEV-ONLY PILOT`/`AD-532` on the D.6 docs surfaces
- CI read-back (`-pr` run): forge branch legs (aislop, rulesync) via `readonly-forgejo` (coord/deploy lanes)
- dev read-back (OWNER/HUMAN-EXECUTED — post-merge only, D13; nothing auto-syncs, B.1): after mirror-sync of merged main, root app `dev` goes OutOfSync once → ONE fan-out fire `--passes 1` → read back: no same-revision double-sync pair (B.2 evidence pattern absent), child roster complete via ownerRef list, all Synced; `readonly-dev-kubernetes` call shapes per B.6 (agents may read, never sync)
- gpu/grow read-back (OWNER-EXECUTED, post-merge, C07 AC7): `readonly-{gpu,grow}-kubernetes` — appset element `values: {}`, root source-4 `valuesObject` = overlays only (empty, D.4), root `metadata.generation` per-push delta → 0 (vs D.2 532219 / D.3 140559 pre-pictures), trailing fan-out same-revision legs become real-vs-no-op (the script's no-early-exit law means default-3 keeps counting idle legs — D18, so the decisive oracle is generation-delta + no-op detail, not entry absence), child Application specs/rendered manifests byte-unchanged; noise baselines (D.2 gpu-ntfy/openbao/warpgate-*, D.3 grow-erp-next/okd/assistant) unchanged

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | De-inline category appset values blob — DEV pilot (H12; done r1–r4 @ 637a9c1d7) | M | 1 | [] | — |
| C02 | Deterministic fan-out convergence (R1-shaped poll) + `--passes 1` as proven flag mode (done r1–r2) | M | 2 | [C01] | the `--passes 1` proof and honest-verdict claim only hold on the de-inlined chain (D1/D2/H5) |
| C06 | Final sweep: docs parity, flag sign-off runbook, stale-tree note, AD-531/AD-542 pointers (done r1–r2b) | S | 3 | [C01,C02] | law/docs/runbook land after both mechanisms are proven in-repo |
| **C07** | **gpu + grow de-inline extension (H13) — pilot trio dev+gpu+grow; g6 carrier + child-parity three-canonical rework + D.6 docs sweep** | M | 4 | [C01,C02,C06] | the two-group tables, leg6 filter, runbook/docs pilot claims and the r7 fence exist only in the C01-r4/C02-r2/C06-r2 shipped state — C07 moves exactly those surfaces |
| C03 | ~~canonical ingress contract~~ — DROPPED (H1) → AD-531 | — | — | — | history banner in file |
| C04 | ~~dev ingress relocation~~ — DROPPED (H1) → AD-531 | — | — | — | history banner in file |
| C05 | ~~proxy-local glob~~ — DROPPED (H1) → AD-531 | — | — | — | history banner in file |

## Wave order
1. C01 (done)
2. C02 (done)
3. C06 (done)
4. C07 — the 2027-01-01 extension; precondition (base-currency merge, D.0.4) already
   satisfied at tip `913209f76` (the 8 remaining legacy copies verify `git diff --quiet
   origin/main` empty; gpu/grow pins read `2026.12.20`), re-checked at chunk head by the
   deploy lane if main moves.

## Initial Deployment (coord mode PR)
**`revision:` does NOT apply to this run** (D13): the mechanism moves only CHILD Applications (`charts/base/templates/appset-charts.yaml:58,67-68`), while this ticket changes umbrella appset TEMPLATES — rendered by the root app from the umbrella path source at the hardcoded prod→`main` revision (dev appset L44-45) — plus CI-side script/workflow files. The former named entry (`charts.searxng`) existed for the C03 ingress pilot, cut by H1. The run's FIRST PR still opens at Initial Deployment per `-pr` law (no revision edit on any entry; agent-deploy pushes the branch + opens the PR). Dev live verification is post-merge by construction: owner mirror-syncs main → one `--passes 1` fire proves convergence on dev; standing revert lever = one-line re-inline revert PR. Pre-merge rehearsal was rejected — retargeting the appset-generated root Application fights controller regeneration (D13).
C07 rides the SAME branch/PR (#689, open at 6332b082e, mergeable live-true): the extension commits (`AD-530 C07 …` subjects, D17) push to the ticket branch; no new PR, no revision: edit; gpu/grow track SpencersLab@main directly (D.2/D.3), so their read-backs need no mirror leg — the flip-precondition order (dev proof → AD-542 → flip, H12(c)) becomes trio proof → AD-542(8) → flip with the C07 merge, which the C07 docs commit states in the runbook §2 order.

## Risks / assumptions
- R1′ (supersedes the original R1): C02 changes a FLEET-WIDE convergence path. Mitigations now ruling-backed: the workflow default stays `--passes 3` (H2), the poll is a WAIT that fails open to the bounded settle, and attempt-ALL + last-pass-verdict semantics are preserved byte-stable.
- R2′ (was R4 — RESOLVED by RESEARCH R1): condition-timestamp polling is dead (unsound, §Q1); the replacement ack (annotation consumption + ownerRef roster + two-stable-reads) is the upstream-blessed stack. Residual: #30848-class stale-cache can still hide a missing child past a green appset — the two-stable-reads guard + error-gates bound it, and the bug-class note ships in C06; 3.7's per-condition `observedGeneration` (PR #30359) is the designated future upgrade (R1 impl #7).
- R3: the 11 appset copies are byte-identical siblings pinned by tests (A.2; proxy-local-blackbox-exporter.sh) — a missync among them is silent. Mitigation: single sweep edit + census greps as AC.
- R5: `helm template` renders at HEAD only; custom-values URLs are annotation-driven and unrenderable locally — parity proofs are render-SHAPE proofs; live convergence proof is the post-merge human dev read-back (B.1, D13).
- R6 (new): the fan-out credential's PATCH rights on ApplicationSets are unverified (cluster RBAC unreadable from agent tiers, B.5). Mitigation: capability detection is in-design (D12) — the fallback lane is a proven, acceptance-covered shape, and C02's grounding step has the owner/operator confirm the RBAC read. Shipped truth (H9): 3.6.6 gateway exposes no appset PATCH route and dev's rbac-cm carries no applicationsets grants — the roster-only lane is the operative one until widening.
- R7 (replan-2): C07 touches LIVE PROD clusters' convergence via merged templates (owner-directed, H13) — the pre/post proof lives outside agent reach (post-merge, owner-executed). Mitigations: the C01 harness already proved child-render parity for gpu/grow ("rollout pre-proof" legs, leg5, D.4); D.4's mechanical byteEqual + key-union censuses pre-picture both clusters; the noise baselines (D.2/D.3) are recorded so read-backs cannot misread pre-existing drift; and if main moves again before the final push, leg1's exactness half fails LOUD (live-main oracle + C01-r4 NIT-1 class) — the deploy-lane base-currency re-merge is the scheduled remedy, never a test edit.

## Open questions
Replan-2 closed the batch round's items and Scout D resolved the one premise it flagged —
`services.grow.customValuesUrls` IS present live (D.3; the launch brief's "absent" read
conflated C.3's monitoring-missing-`valuesObject` item), so nothing is owed there. The
leg6 subject-lock (Scout D open_q1) is RULED D17 (extension commits `AD-530 C07 …`, pattern
widened to `C(01|07)`); the g6 `GPU_SENT_BASELINE` move (open_q2) is inseparable-per-law,
not a choice, and lands in C07. The two plan-decided items (D12 capability detection, D13
`revision:`-not-applicable) stand. Standing owner legs unchanged: post-merge dev proof fire,
the AD-542 board-card re-title 10→8 (bookkeeping C07 hands back in its RESULT), and the
eventual `--passes` fleet-flip sign-off.

- **OQ-C07-1 (operator fact, one line).** The fan-out syncs under identity `mcp-bot` on
  gpu/grow while dev's observed waves were `tms@` human (D.2/D.7, attribution uncertain —
  operator fact, not verifiable from agent tiers). Only needed to label CI-vs-human history
  legs in the C07 AC7 read-back; the generation-delta oracle works regardless. — best guess
  taken: proceed, treat `mcp-bot` as the CI sync-fanout identity; surface in RESULT rather
  than block planning. — impact: cosmetic detail on the owner read-back, nothing in the diff.
