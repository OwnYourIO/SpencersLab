# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- EXPLORE.md section ids (A.n / B.n / C.n) are the evidence citations for every
  design claim here; chunk files cite, never restate.
- Repo law stands unchanged for every chunk: never bump chart versions (CI lane),
  ExternalSecret+Bitwarden sentinels, no kubectl apply, service-trio rule,
  appset templates run `goTemplate` + `missingkey=error` (all optional fields
  guarded — skills/cicd-helm-chart-creation references/values-and-appset.md
  "Go template safety").
- Dev-cluster live verification steps are OWNER/HUMAN-EXECUTED wherever no
  automated exists: NOTHING on dev auto-syncs (B.1 — root apps and children
  alike; `services.dev.selfHeal` inference "false", B.1/B.5), so every sync is a
  human or CI action. Read-backs use the B.6 call shapes via
  `readonly-dev-kubernetes` (agents may read, never sync).
- Helm needs `export PATH="$HOME/.local/bin:$PATH"` (AGENTS.md recipe); umbrella
  and charts/base renders go through the scratch-copy + `helm dependency update`
  method (tests/base-appset-revision/surface.sh pattern) — never a bare in-tree
  render of a dep-carrying chart.

## Decisions
- 2026-12-30 plan: D1 — the ticket's acceptance anchor is the repo's own standing
  ruling: `scripts/argocd-fanout.py --passes 3` retires to `--passes 1` when the
  ordering fix lands (A.3, docstring "PASSES"). "The ordering fix, separate
  card" IS this ticket; Done = the workflow steps at
  `.forgejo/workflows/push-argocd.yaml:190,237` read `--passes 1` with CI green.
- 2026-12-30 plan: D2 — single-pass mechanism = TWO levers, not waves.
  (a) C01 de-inlines the whole-values blob from the category appset list element
  (`values: {{ index $ "Values" | default dict | toJson }}`, A.1/B.2): that blob
  is what makes the appset controller rewrite the root Application's own
  source-4 `valuesObject` after every root sync, forcing the second root sync
  (the same-revision double-sync pairs, B.2). Git values already reach both root
  sources via `valueFiles` (service values + customValuesUrls, A.2), so the blob
  is redundant input — after removal the regenerated root spec equals the applied
  one and the root self-update hop dies at the source.
  (b) C02 makes the fan-out's fixed 10s settle an event-poll (appset
  regeneration observed, then children re-list) so one pass is deterministic;
  the flag itself needs no code change to retire (A.3).
  Rejected: sync-wave tuning — waves order resources WITHIN one Application,
  not across the appset→app chain, and dev carries zero wave annotations today
  (B.3; the owner's "suspects" line is answered by this rejection, recorded).
  Rejected: Argo CD 3.6 progressive syncs — feature-gated, absent key ⇒ default
  off (B.5), adds an ApplicationSetRollout CRD class for an effect D2(a)+(b)
  reach with existing machinery; revisit only if polling proves insufficient.
  Rejected (as a plan choice): flipping `services.dev.selfHeal` to true — the
  fleet keeps automated off by owner ruling (cf-139 OQ1, A.3); it stays an owner
  lever, surfaced as plan Q6, and the acceptance test is defined under the
  no-automated posture exactly as live.
- 2026-12-30 plan: D3 — ingress relocation mechanism = chart-local render under
  a canonical contract (the target shape that already lives on dev: coder,
  gpt-researcher-backend, mcp-multi-server, B.4; hivetools generic-mcp-ingress is
  the working generator precedent, C.3), NOT a base-chart fleet renderer.
  The base renders Ingresses for all apps would keep object ownership on the root
  app (the split this ticket exists to kill) and hits the registry constraint:
  `version:`-sourced apps skip `valueFiles`
  (charts/base/templates/appset-charts.yaml:100-103, C.6.1), so base cannot read
  chart values files for the registry half of the fleet; a chart that renders its
  OWN ingress needs nothing from the appset beyond the params it already injects
  (domain/clusterName/serviceName/appName/namespace, appset-charts.yaml:76-85).
  "ONE base generator emitting all objects per cluster" is satisfied as: ONE
  canonical template + value schema, standardized by the base layer's parameter
  contract and pinned by a test suite; the "objects for all charts in that
  cluster" set is exactly the union of child-app renders. Rejected alternatives
  (base-rendered fleet from service-values slices; a `charts/` library chart —
  none exists, C.3; git file-pattern generator reading chart values at appset
  render time) recorded with these reasons. Plan Q3 carries the wording-strictness
  confirmation to the owner round.
- 2026-12-30 plan: D4 — absorb-or-retire roster for the nine fork behaviours
  (C.1/C.6.2), decided per fork: media collision-guard (key==serviceName
  collapse) ABSORBED into the contract (it is a correctness rule); home/grow
  per-entry `subDomain`/`domain` + `<name>-cert` ABSORBED as optional keys
  (`domain:`, `certSecret:`); homepage annotation block ABSORBED as per-entry
  keys gated by `dashboardProvider` staying a service-level switch; gpu/gpu-ai
  blanket `default-llama-timeouts@kubernetescrd` ServersTransport RETIRED as a
  blanket (the fork's own `# TODO: Make this only apply to llama-swap`, C.6.2) —
  contract key `serverTransport:` is opt-in per entry; dev's fixed serviceName
  secretName form (hardcoded `wildcard-cert` + dated comment, C.1) becomes the
  canonical rule, superseding infra/monitoring/proxy-backup's conditional form.
- 2026-12-30 plan: D5 — the named latent bugs (C.6.3: grow serviceName TLS-host
  mismatch; proxy-remote dead `$secretName`; monitoring appset missing
  `valuesObject:`; grow dead `$valuesKey`; literal `$.Values.*` pseudo-template
  strings in proxy middleware paths) are NOT carried into the canonical contract.
  Forks stay byte-frozen on prod until their category's follow-up retirement
  (out of scope here — dev experiment only, card owner directive); the proxy
  middleware substitution contract is preserved-or-killed deliberately inside
  C05, with the regex-substitution kept if parity demands (C.1 proxy-middleware
  L5-6).
- 2026-12-30 plan: D6 — object-identity law for every migrated Ingress: the
  canonical name formula reproduces today's `<subDomain | replace "." "-"
  -ingress>` output byte-for-byte for existing hosts (C.6.5 — infra's dotted
  `seaweedfs-filer.infra` serviceNames depend on the transform), and the
  `namespace: default` invariant is documented, not templated away (C.6.4;
  proxy-local's per-entry namespace stays its own quirk). Ownership flips
  (root app → child app) are cutover-sequenced per values-and-appset.md "Moving
  templates…" — with automated off on dev nothing auto-prunes, so the recipe is:
  child renders new copy under a CANARY host first (C03), then post-merge the
  umbrella entry retires and the real host adopts (C04), human-synced.
- 2026-12-30 plan: D7 — experiment surface is dev only; every template edit that
  touches shared machinery must render byte-identical on the other 12 categories
  (or unchanged-by-gate for charts), proven by the render-parity harness in each
  chunk's Validation, not asserted.
- 2026-12-30 plan: D8 — Initial Deployment names ONE entry for the
  `revision:` edit: `charts.searxng` in `services/dev/prod/values.yaml`
  (`revision: ad-530-refactor-appset-sync-ingress`), because C03's pilot renders
  the ticket-branch copy of `charts/searxng` on dev. Whether the ticket branch is
  visible to dev at all is an owner leg: dev's root app tracks
  CuratedForest/Dev.git@main (a mirror of SpencersLab main, B.1), and branch
  reachability through that mirror is plan Q4 — the PR end-state itself (repo law)
  stays human-merged regardless.
- 2026-12-30 plan: D9 — proxy-local "more glob" working interpretation is the
  Scout C (a)+(b) hybrid: values-list condensation behind two profile defaults
  (~70% of the 55 entries repeat the SSO-chain vs crowdsec-only shape, C.4), plus
  an opt-in per-entry-file glob read (helm `.Files.Glob` over bundled entry files)
  as the discovery shape; the git-generator-appset reading (C.4-a full form) stays
  a documented alternative, NOT implemented — the hub objects belong to the
  umbrella render, not to per-entry Applications. Confirmation is plan Q1 (the
  owner sentence is truncated on the card).
- 2026-12-30 plan: D10 — `cluster`-host ingress (backend `argocd-server`) stays
  umbrella-owned on every category: its backend Service is a root-app-owned
  control-plane object, so no child chart can own that Ingress (C.1 entry census,
  B.4 ownership split). The rule generalizes: umbrella keeps exactly the entries
  whose backends the root app owns.
- 2026-12-30 coord (C01 fold, H6): home carve-out RULED INTO the de-inline law — home's argo-url templatePatch dig reads `.values.subDomain`, so home's appset element keeps a STATIC `subDomain: home-lab` key (template constant mirroring `services/home/prod/values.yaml:16`, never git-flowed — the propagation cycle stays dead) and the dig chain `dig "subDomain" .metadata.annotations.clusterName .` keeps its clusterName fallback; hit proven equal to the live URL (readonly-home read). C06 docs-parity must state this rule (dev's open_question 2) plus the dev baseChartVersion Renovate-blind comment-order fact (open_question 1) as catalogue items, not new work.
- 2026-12-30 coord (C01 round 2 routing, H7): reviewer's CHANGES_REQUESTED is the Task-4 re-home class — mechanically in C01's written scope (plan convention: suite-green; t5b/t10 precedents in-repo), so round 2 routes back to the C01 dev session covering items 1–7 (six sibling suite re-homes + child-parity CHUNK_BASE keying with post-merge honest skip; the de-inline commit itself stands unchanged per the review). Items 8 (masked stale-transport suites), the plan's literal AC2 grep-wording correction, and the pre-existing-red roster (services-values-pins v3, chart-pin-extraction-guard g3, forgejo-ssh-gateway t2, forgejo-lfs t9-baseline, dev-mcp-fleet t10) land in C06's AC/battery text — coord extends C06's chunk record at its launch, no replan round needed for a roster append.
- 2026-12-30 coord (C01 close, H8): round-2 review APPROVED 068c1a639 (no-relaxation audit passed; stamp deviation accepted, law-forced; child-parity keying proven). MINOR-1 (leg6 REMOVED allowlist misses mid-chunk stamp lines when re-keyed at the round-1 parent) — CARRIER DECISION: fold into C06's battery text (one-regex allowlist extension mirroring ADDED, or the usage-line restriction) rather than a third dev round; C06 already owns the stale-assumption roster (items 8+) and the AC2 wording fix. C01 done-gate now waits only on the pushed-CI read-back at the new head.
- 2026-12-30 coord (owner batch round, H1): SCOPE CUT — the owner rules all ingress work out of this ticket: "after reflection, I've decided to take a different approach for ingress that I'll pursue later. Please drop that work from this request. I'm really only concerned about values propagating through argocd objects." Consequences: D3/D4/D5/D6/D10 become evidence-for-later (byte-frozen in this file), plan chunks C03/C04/C05 drop, Q1/Q3/Q7/Q8 moot; a follow-up Inbox card records the deferred ingress work with its grounded base. Replan round to agent-plan.
- 2026-12-30 coord (owner batch round, H2): Q2 answered — the `--passes 3 → 1` retirement STAYS flag-gated per fire on prod lanes; the workflow keeps `--passes 3` default until the owner signs off the dev proof. D1's Done-gate re-cast: Done = deterministic polling convergence lands + `--passes 1` available behind the per-fire flag; the fleet flip itself is the owner's sign-off leg (supersedes D1's completion wording, anchor intent unchanged).
- 2026-12-30 coord (owner batch round, H3/H4): Q4 answered — the owner will mirror-sync the ticket branch to CuratedForest/Dev.git, so the `revision:` Initial Deployment pattern is live on dev; the named entry must now be values-relevant (the old `charts.searxng` rationale was C03's ingress pilot — re-name in replan). Q5 confirmed Type=refactor. Q6 answered — automated sync stays off on dev (cf-139 OQ1 stands); acceptance = one human/CI root sync + one polled child sweep.
- 2026-12-30 coord (research R1 fold, H5): RESEARCH.md R1 verdicts bind C02's design: ApplicationSet has NO `observedGeneration` on 3.6 and `SetConditions` preserves `lastTransitionTime` on unchanged conditions → the plan's timestamped-condition poll is provably unsound (#30359 landed only post-3.6; #30848, #30473). C02's poll becomes: `argocd.argoproj.io/application-set-refresh` annotation CONSUMPTION as the controller's built-in ack + ownerRef-keyed child-roster equality + two-stable-reads guard; conditions are error gates only; bounded-settle fallback stays. Progressive syncs stays rejected, now citation-backed (Beta in 3.6, #28927 open, refresh-barrier hop + open race campaign). Open for replan/dev: whether the fan-out's credential holds ApplicationSet PATCH rights (needed for the refresh-annotation handshake); else roster-equality polling only.
- 2026-12-30 plan (replan, executes H1): D11 — SCOPE recast: ingress work (C03/C04/C05, contract doc, host-collision census) is CUT and frozen as evidence for AD-531 (follow-up card, owner-ruled approach TBD there). D3–D6/D9/D10 stay byte-frozen in this file as the grounded base AD-531 starts from; the chunk files for C03/C04/C05 stay in `chunks/` with DROPPED banners (history, never executed). Ticket scope = values propagation only: C01 + C02 + final sweep.
- 2026-12-30 plan (replan, executes H5): D12 — C02 poll design re-cast per RESEARCH R1: (a) trigger+ack via the self-removing `argocd.argoproj.io/application-set-refresh` annotation (its removal = a completed reconcile; bypasses the repo-server revision cache — R1 §Q1-synthesis, implication #2); (b) child ground truth = `Application` list keyed on ownerReference→appset (the controller's own index shape, R1 impl #3) compared against the EXPECTED roster derived repo-side from the touched checkout's `services/<cat>/prod/values.yaml` `charts:` map (enabled-gate aware) — `status.resources`/`resourcesCount` banned as oracle (empty-init #23985, stale-tree #30848, 5000-truncation); (c) two-consecutive-equal-reads guard for the #30473 transient-prune window; (d) conditions = error gates only (`ErrorOccurred=True`/`ResourcesUpToDate=False` → fail-fast RED, never a completion signal); (e) bounded-settle fallback kept (today's semantics as cap). PATCH-rights unknown (dev cluster RBAC unreadable from agent tiers, B.5) → capability detection INSIDE the script: first PATCH attempt; 403 → log `ack=unavailable`, continue on (b)+(c)+fallback — acceptance criteria carry both lanes, so the fallback is a designed passing shape, not a degradation (R1 open-question #1 answered structurally).
- 2026-12-30 plan (replan, executes H3): D13 — Initial Deployment: the `revision:` pattern DOES NOT APPLY to this run. Reasoning: `revision:` is read only by `charts/base/templates/appset-charts.yaml:58,67-68` for CHILD Applications' sources; C01/C02 change umbrella appset TEMPLATES (`services/*/prod/templates/appset.yaml`, rendered by the root app from the umbrella path source at `targetRevision: main` — dev appset L44-45 hardcodes the prod→main ternary; there is no per-service branch knob) plus CI-side script/workflow files (executed on the forge, never cluster-sourced). The old `charts.searxng` naming existed solely for the ingress pilot (C03, cut by H1). Consequence: dev live verification is POST-merge by construction — owner mirror-syncs main to CuratedForest/Dev.git, the dev root app goes OutOfSync on its own, one `--passes 1` fan-out fire proves convergence; standing revert lever = a one-line re-inline revert PR. A pre-merge branch rehearsal would need a manual retarget of the appset-GENERATED root Application (regeneration overwrites it) — rejected as fighting the controller; the PR itself still opens at Initial Deployment per `-pr` law.
- 2026-12-30 plan (replan, executes H2): D14 — Done-gate re-cast: Done = deterministic polling convergence lands in `scripts/argocd-fanout.py` + `--passes 1` ships as a PROVEN mode reachable per fire (manual-dispatch leg gains a `passes` input; the push-path workflow default STAYS `--passes 3`), with the fleet flip to 1 an explicit owner sign-off leg (C06 ships the one-line runbook; R1 impl #4 — no upstream signal makes a single pass provably enough, so the keep-3 default is also the technically-conservative posture).
- 2026-12-30 plan (replan): D15 — chunk ids stay stable for history (role rule "renumber only pending ones" yields to the coord's drop-banner bookkeeping: C03/C04/C05 records persist as `dropped`, the final sweep keeps C06's id); C06 trims to: fan-out flag sign-off runbook, tests re-home completion + full battery, de-inline docs parity (`.rulesync/` sources → regenerate), the #30848 stale-tree bug-class note, and the AD-531 pointer; host-collision law and the ingress fork catalogue are OUT (AD-531 inherits them, DECISIONS D4/D5 stay frozen for it).
- 2026-12-30 coord (C02 fold, H9): the ack-lane GROUNDING is live truth for C06's runbook — Argo CD 3.6.6 exposes no ApplicationSet PATCH route on the gateway and dev's argocd-rbac-cm carries no applicationsets grants, so the operative lane TODAY is roster-equality + two-stable-reads only; the ack lane ships implemented + mocked, inert until the post-3.6 widening (R1 impl #7 revisit marker). C06 battery extends child-parity per C02 dev open_q1–2 (leg6 REMOVED allowlist + leg5 BLOB_BASE staleness guard — AD-519-era origin/main drift proven). The dev's in-scope mechanical repairs (dead jq list-arm paren that silently killed every `select=` dispatch since its landing commit, forgejo a3/a5/a6 drift legs, t15 subject remap) stand as unmasked pre-existing fixes under the C01 fail-stop law — subject to the round-1 review's no-relaxation audit.
- 2026-12-30 coord (C02 round 2 routing, H10): review MAJOR-1 accepted — roster oracle omitted charts/base cluster-wide defaults (hivetools, reloader via appset-charts.yaml:16 helm-merged range), live equality unreachable, mechanism inert as shipped. READ AS MECHANICAL D12 FOLD, not a plan-shape change: the poll design stands, only the derivation's input set is corrected (merge charts/base/values.yaml charts defaults into expected_child_roster + t18 merge arms + parse-vs-render cross-check executed pin). Round 2 → C02 dev session. AC5's owner post-merge fire must read converged=true honestly after this fix — it is the proof the amendment lands. m-1 + leg5 pipefail-silent fix ride C06's battery wording (carriers already rostered H8/H9).
- 2026-12-30 coord (owner in-session directive, H12): SCOPE NARROWS AT EXPERIMENT LEVEL — de-inline ships for DEV ONLY. The 10 other category appsets revert byte-exact to origin/main form (blob stays there until rollout). Consequences ruled: (a) DELIBERATE sibling fork — child-parity leg1 uniformity becomes two-group pinning (dev canonical de-inlined + 10 legacy byte-equal origin/main, dated fork comment per g7 law); census legs invert (dev zero-hit, legacy 10 present-by-design); (b) C02's poll STAYS fleet-wide (superset-wait, default 3 — no behavior regression for blob-carrying cats; their self-rewrite cycle simply persists until rollout, which is exactly what the owner's dev-first posture accepts); (c) runbook/docs re-order: dev proof → fleet de-inline ROLLOUT (its own follow-up card) → `--passes 1` flip — flip preconditions name the rollout; (d) docs law wording becomes phased ("dev carries values:{}; the others keep the legacy inline until rollout" — never a fleet-true claim); (e) PR #689 body end-state blocks gain the scope-recast line; AD-532 follow-up card at board recovery — CORRECTED 21:40: the rollout card minted as **AD-542** (`8areEsWTqcoDxizZe`); AD-532 is a different card entirely (dev's r2 guess was wrong; docs corrected in 02b7cbe60). Move Review→Executing + reopen comment landed after a brief dev-boards timeout window.
- 2026-12-30 coord (C06 fold, H11): answers to the C06 dev's ledger asks. (1) H1/AD-531 naming: the intake pointer lives in the runbook §6; ledger D11/D15 already name the card — H1's prose stands as the ruling moment, no rewrite of frozen entries. (2) The r1/§4 two-file re-pin is RULED a C06 deviation-accepted — in-ticket unmask: C02's $PASSES threading broke a leg green at 514efd26e; the re-pin moves pinned bytes to shipped bytes, nothing deleted; audited no-relaxation by C06's review rather than re-opened on C02's record. (3) Whether the dispatch `passes` input's default moves with the fleet line at flip time: NOT decided in-ticket — rides the close-out PR ## Open questions for the owner (runbook §1 states both readings). (4) forgejo-push-argocd header pin-list cosmetics: recorded, deferred. Generated AGENTS.md rides the same commit as its .rulesync source (repo law, rulesync generate --check green).
- 2027-01-01 plan (replan-2, executes the owner directive recorded as H13): D16 — EXTENSION: `gpu` + `grow` join the canonical de-inline group; the pilot trio is dev+gpu+grow, AD-542's scope narrows 10→8 legacy categories. Grounded by EXPLORE Scout D: both are BLIND-DE-INLINABLE (exactly one `.values` read each — the merge legs gpu L87 / grow L78, no home-class dig, D.0.1/D.1); the blob is live-redundant on both prod clusters (valuesObject == element blob byte-for-byte, 51,739 B/42 keys gpu, 3,802 B/16 keys grow, overlays ∅ — D.4); the cycle runs there today as fan-out triples (D.2/D.3). The brief's grow-premise correction stands: `services.grow.customValuesUrls` IS present live (D.3 — the launch-brief "absent" claim conflated C.3's monitoring-missing-valuesObject item); no question owed. C07 owns: both template edits, the g6 carrier, the dev-copy pilot-comment correction, the child-parity three-canonical rework (D.5 inventory), the D.6 docs sweep, and the AD-542 ledger note. Rejected alternative: keep gpu/grow in AD-542 (owner pulled them forward — dated directive governs).
- 2027-01-01 plan (replan-2): D17 — leg6 subject-lock RULING: name the extension commits `AD-530 C07 …` and widen the suite's `-E --grep='^AD-530 C01'` (L446) to `'^AD-530 C(01|07)'` in the same rework commit. Reasons: (a) subject↔chunk honesty — C01 is closed at its approved commits (637a9c1d7 history frozen); an `AD-530 C01 extension:` subject would reattribute new content to a done chunk and drag r4's review context onto fresh bytes; (b) leaving the pattern C01-only does NOT cleanly "ride the worktree fallback" — the subject-locked sweep would resolve to the old r3 tip and UNDER-READ C07's own services/ moves (containment silently unchecked for the extension class — exactly the mask-shape r4's tamper-A control was built to catch); (c) the pattern is one line in the file C07 must rework anyway for the three-canonical line table (D.5.6), re-proven at all keyings. Alternative rejected: new grep per chunk forever — the pattern is a CARD-scope filter (`AD-530 C..` could serve as a one-time generalization); the minimal `(01|07)` enumeration is chosen so a future AD-542 copy of this suite cannot inherit silent breadth it never tested.
- 2027-01-01 plan (replan-2): D18 — the live read-back oracle is REAL-vs-NO-OP, not entry count, on the default path. Grounding: the shipped fan-out keeps its no-early-exit law (`scripts/argocd-fanout.py:937-943` — every round runs even after an all-green one, "an idle re-sync is seconds"), and the fleet default stays 3 until the owner flip (H2/D14), so pushes on gpu/grow keep producing three sync POSTs per revision even once the self-rewrite cycle is dead — D.2's triples become idle legs, not absent entries. The count-above-1 read is true ONLY for a `--passes 1` proof fire (the dev C02-AC5 shape). C07's live AC therefore keys on: root `metadata.generation` delta per push = 0 after rollout (vs today's ≥1 rewrite bump — the valuesObject rewrite is the only spec mover), root source-4 `valuesObject` = annotation overlays only (empty on both, D.4), appset element `values` = `{}` live, and child Application specs/rendered manifests byte-unchanged (D.4 key unions 42/16 exact). Stated plainly in the chunk so the owner's read-back cannot fail a working system over an arithmetic artifact of the keep-3 ruling.
- 2027-01-01 plan (replan-2): D19 — the extension ships as ONE chunk (C07), not C07+C08: the census ok-lines, dev's pilot-comment text, the runbook/docs pilot claims and the suite tables are parity-pinned to each other (any intermediate tree would state a false group count — the same law that merged code+docs per role-plan step 5's cohesion rule, and the H12(d) docs-law wording rule). Commit ORDER inside the chunk is dev's call (template+g6 carrier first, docs/rulesync set second); the AC is the state at chunk head.
- 2027-01-01 owner-directive + approval (H13): pilot group EXTENDED to dev+gpu+grow by owner instruction ("apply that to gpu and grow too"), shape APPROVED as planned including D17's subject-lock widening and D18's re-oracled read-backs; OQ-C07-1 answered — gpu/grow fan-out syncs carry CI identity mcp-bot, so post-merge read-backs label mcp-bot legs as CI and named-user legs as human. AD-542 narrows to the remaining 8 categories (card re-title is coord bookkeeping at C07 close). Base-currency past #713 confirmed already merged at tip 913209f76 by the deploy lane (merge verification leg standing).
- 2027-01-01 coord (base-currency-2 fold, H14): merge 913209f76 (post-#713) pushed, CI green incl. the legitimate build-containers leg (immich-postgres Dockerfile entered the PR surface via main, not this ticket). Default-keying leg1 GREEN against the re-pinned main. The carrier's keying-red findings (CHUNK_BASE=953c63aec / 0babdfc3c red as pure #713 re-pin artifacts, zero real escape proven) are RULED INTO C07's existing suite rework (D19 cohesion): re-anchor the advertised historical keyings to post-#713 references, re-record leg1/leg6 history tables, restate the suite header's keying contract — no separate round, no silent staleness. GPU_SENT_BASELINE=1 stands until C07's same-commit move (g6 law). AD-542 re-title to 8 cats scheduled at C07 close.

## Deferred
- Retirement of the remaining 8 categories' `generic-ingress.yaml` forks +
  proxy-remote/proxy-local template rewrites onto the canonical contract — the
  fleet rollout is a follow-up ticket after this one's dev experiment + owner
  ratification of D3/Q3 (C06 ships the rollout checklist, not the rollout).
- `personal`/`backups` published appset charts (1.1.1, out-of-repo, A.1) ride the
  end-state by pin bump only; nothing here touches them.
- Gateway API / IngressRoute consolidation (traefik ingressroute-healthcheck,
  proxy-local IngressRoutes stay as-is; gateway CRD reads 403 on the readonly
  tier, B.5 — census impossible from agent sessions anyway).
- The `baseChartVersion` pins' renovate flow (A.3) — untouched by design; the
  de-inline keeps the `appName: base` comment pair + pin lines byte-intact.
