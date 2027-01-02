# Decisions — AD-538 generic-k8s + homepage

Append-only log. Only plan/coord write here.

- 2026-12-30 · **Coord mode = PR** — card Coord stamped `coord-board-pr`, consumed as PR through the boards-kickoff Coord transition read (owner directive 2026-12-12 makes PR the board family default launch; owner asked to "run it" with defaults).
- 2026-12-30 · **Model = inherit everywhere** — owner directive "run it using the model you're currently running"; session record reads openrouter/qwen/qwen3.8-flash (variant default); no `model` passed on any launch; this specific ask overrides the unlabeled-card assume-Local routing (boards-pickup Provider filtering override path).
- 2026-12-30 · **Type ticked `feat` at creation** — owner said "create the card with defaults"; Type is needed to derive the slug (`ad-538-feat-…`) before planning; the tick is the creation-default reading of the ask. All other checklists left blank → blank defaults govern.
- 2026-12-30 · **Lifecycle = blank → standard nine-stage default loop**, recorded; matches the owner's explicit run order (Exploration → research rounds in series → planning → implementation → final review → deploy watch).
- 2026-12-30 · **Research runs IN SERIES** — owner explicitly directed the research questions be investigated in series; overrides the default fan-out for the research rounds (explore scouts may still fan out; ceiling 4).
- 2026-12-30 · **Exploration split by object type** — owner directed; scouts: gateway/ingress+SSO patterns, pvc/persistence, secrets/ESO+custom-values, homepage+appset surface. All write named sections in the ONE EXPLORE.md.

## Plan-of-record decisions (agent-plan, 2026-12-30)

- 2026-12-30 · **generic-k8s dep resolution = `repository: file://../generic-k8s`** — the sibling
  dep is declared in each consumer's Chart.yaml; verified 2026-12-30 by experiment (helm dep up
  fetches the sibling directory, renders; vendored tgz stays gitignored per `.gitignore:3`).
  Rejected: oci:// forge-registry pinned dep (branch-time publishes don't exist pre-merge —
  would gate every consumer render); committed tgz vendoring (gitignored tree, drift);
  `type: library` chart (repo-first idiom, R4 Open-3; revisit only when umbrellas need the
  helpers too). Fallback recorded: if ArgoCD repo-server refuses file:// at the Initial
  Deployment read-back, pivot the stanza to the published oci:// dep with `version:` pin.
- 2026-12-30 · **Cross-cluster facts enter via the `generic-k8s:` subtree, filled by custom-values
  app blocks** — the appset injects domain/clusterName only at chart ROOT and the per-app-block law
  (appset-charts.yaml:39) forbids top-level reach into children; so each seat's
  `custom-values/<cat>/prod-values.yaml` homepage block carries `generic-k8s: {domain,
  clusterName, subDomain?}` (gpu langflow existingClaim re-point precedent, EXPLORE B.4). Rejected:
  dotted appset-parameters in charts/base (slow lane: base is consumed at a published
  baseChartVersion pin; the bump rides the renovate/main lane, not this PR).
- 2026-12-30 · **generic-k8s renders only the ban-kept classes** (static claims/PV pair, leg-list
  ES, gateway Ingress/IngressRoute objects, annotation helpers); workload/services/configMaps stay
  borrowed through each chart's `app-template:` block (R4 §B borrow-list). The chart ships ZERO
  dependencies (dep-less sibling; a nested app-template/common copy is a measured crash).
- 2026-12-30 · **ESO leg roster lives in the CHART defaults, UUIDs in custom-values, unfilled legs
  render NOTHING (sentinel-guarded)** — chosen over the majority unguarded shape for
  charts/homepage only, because the hub must stay Ready while ~14 mints are owner-side; unfilled
  sentinel → NotReady-pod was the rejected alternative (it bricks the pilot). Guard idiom precedent
  `charts/zigbee2mqtt/templates/secret-zigbee2mqtt.yaml:1`.
- 2026-12-30 · **Homepage seats: 9 explicit per-category `charts:` entries + proxy-local existing;
  proxy-remote carved out (no ESO); backups/personal = owner legs** — rejected the
  base-`charts:` auto-everywhere shape (unasked clusters incl. cherry; proxy-remote inexpressible;
  EXPLORE D.3 open_question 2 answered: explicit).
- 2026-12-30 · **Hub-parity default governs C02** — the rewritten chart's DEFAULT render must equal
  today's hub config (plus the intended `tab:` keys), so the branch pin at Initial Deployment is a
  no-drama hub upgrade; per-cluster differences arrive only via custom-values.
- 2026-12-30 · **FUN/INFRA placement + zero-cred-everywhere** per plan §7: header info widgets are
  tab-global (R1 §A constraint) — Infra stats ride as service-card widgets, kubernetes+traefik+
  search+logo+datetime on every instance, resources skipped fleet-wide (container-scoped), weather
  default keyless open-meteo (best guess, OQ16), calendar = *arr + ical slots (owner feed choice).
- 2026-12-30 · **Widget URL law** — same-cluster = in-cluster service DNS; hub cross-cluster =
  mesh clusterBase hosts; never SSO-fronted public hosts for server-side widget fetches (R3 §C).
- 2026-12-30 · **SSO enum = per-role choice strings** (R2 §E spec): cluster `[none|app-oidc]`,
  proxy-local `[hub-default|redirect|none|ip-wall|app-oidc]` (+P2 key set), proxy-remote
  `[inherited]`; middleware objects stay hub-owned, free-string `middlewares:` stays the escape
  hatch; per-cluster plugin deployment (cluster+P1) parked as owner decision (R2 implication 3).
- 2026-12-30 · **route leg vocabulary ships accepted-but-loud-failing in v1** (OQ2 best guess);
  annotation helpers are plain `_helpers.tpl` inside generic-k8s (OQ3); app-template pin bump
  deferred to a dep card (OQ1) — the design needs no ≥5.2 keys.
- 2026-12-30 · **Initial Deployment entry = proxy-local `charts: homepage`** — the run's revision
  pin replaces the stale ad-521 pin on the same line (one entry, -pr law); blackbox ad-526 pin
  drop rides C06.
- 2026-12-30 · **LARGE test confirmed** — plan touches >=4 categories/charts; Planning HITL stop
  expected at approval (coord QUESTIONS.md 2026-12-30 open item resolved as "plan is LARGE, yes").

## Rework decisions (agent-plan rework, 2026-12-30 — owner batched answers, Q20 approved subject to rework)

- 2026-12-30 · **Q1 overturned → pin bump IN THIS TICKET** — app-template bumped to **5.5.2**
  across all 63 dependent charts (owner: "current stable you see fit"; 5.5.2 = upstream latest
  2026-12-28, R4 §0; NQ4 records the 5.4.0 fallback if 5.5.x schema rejects previously-valid
  values without a mechanical fix). Only the dependency PIN + lock move; chart `version:` stamps
  stay CI-minted. The old DECISIONS rejection ("dep-lane churn") is superseded by this ruling;
  the dep lane keeps tracking the pins after the sweep. Chunk renumbered to C01 (wave 1).
- 2026-12-30 · **Native `externalSecrets:` evaluated and DECLINED for the widget roster** —
  at the new floor the native key is available, but app-template renders its `data` as a
  replace-wholesale LIST with no per-leg disable; the ticket needs a per-leg MAP + unfilled-item
  guard (plan ruling 6), which the generic-k8s template owns. rawResources is used by generic-k8s
  for NOTHING (its templates are plain manifests); it remains the escape hatch only for
  IngressRoute/Middleware/PV/SecretStore-style objects, per the owner's own carve. Native key
  documented as the simple-consumer path (C02 README.md at chart root, C08 docs); migration of
  the ~100 existing ES templates deferred (plan Out-of-scope + STATE deferred).
  (dated fix 2026-12-31: C02's doc-of-record is chart-root README.md — templates/*.md is
  rejected by helm lint — and the shipped SecretStore leg follows the cited fleet prior art
  `external-secrets.io/v1` + `provider.webhook`, not the generic/apiVersion wording the original
  plan ruling 6a carried; plan prose corrected beside this note)
- 2026-12-30 · **Q4 overturned → Grafana KEPT** — chunk leg chosen over pure owner leg (owner
  recommendation): C06 flips `auth.basic.enabled: true` in services/monitoring (reversible
  one-line, owner-visible in PR body); owner legs = local server-admin user + `grafana-homepage`
  mint; C07 ships the hub card live-on-mint.
- 2026-12-30 · **Q6 overturned → per-host path-wildcard redirect URIs** (`https
  start.<cluster>.<domain>/*` kcadm leg, realm SpencersLab); existing exact hub entry untouched
  (NQ2); recorded risk: OAuth 2.1 strict-equality BCP deviation, owner accepted.
- 2026-12-30 · **Q11 overturned → calendar feed = WeKan AI-Dev ics**
  (`/api/boards/<boardId>/calendar.ics?authToken=`, boardId TNQJ2BrXenZovngTS from STATE kickoff);
  the tokenized URL IS the secret → `wekan-homepage` LOGIN item → `HOMEPAGE_VAR_ICS_WEKAN`.
  NQ1 needs-research flag: route presence/auth behavior + per-seat URL reachability verified via
  a one-call readonly-home-kubernetes probe inside C07 — non-blocking (worst case the card stays
  commented), no research launch required before C01.
- 2026-12-30 · **Q16 overturned → BOTH weathers** — open-meteo keyless default AND openweathermap
  live; OWM One-Call key rejoins the mint list; `weather.lat/lon` config keys ship with an
  `# OWNER-VALUE:` marker (NQ3).
- 2026-12-30 · **Q17 overturned → thin per-namespace SecretStores join the vocabulary** —
  generic-k8s `eso.store {create, name, url}` renders the warpgate-prior SecretStore CR in the
  consuming release's namespace; pilot keeps `create: false` (all seats in `default` where the
  deployed stores live — EXPLORE D.6.1/C.5), so the shipped pilot behavior is unchanged;
  bw-cli NetworkPolicy reach for future out-of-`default` seats recorded as that seat's problem.
- 2026-12-30 · **Chunk renumber** — old→new C01→C02, C02→C04, C03→C05, C04→C06, C05→C07,
  C06→C03, C07→C08; new C01 = pin bump. Ids re-sequenced to the wave-order contract law; every
  chunk was pending, no done state disturbed.

## Replan append (2027-01-01, agent-plan — owner design ruling, post-complete)

- 2027-01-01 · **DEFERRAL SUPERSEDED: appset dotted-parameter injection lands IN the ticket as C10**
  — owner ruling (verbatim): "in custom values you're setting domain and clusterName, those should
  in fact be coming from the appset/values on the cluster secret." The STATE deferred row
  "base-chart dotted-parameter variant" is struck. Facts: the child Applications ALREADY receive
  root domain/clusterName from cluster-secret annotations (appset-charts.yaml:76-79, C04
  review-verified; C05 live-reads dev=scifi.farm / home-lab correct); the custom-values mirror
  existed ONLY because subcharts can't see root values (appset-charts.yaml:39 per-app-block law) —
  dotted params (`generic-k8s.domain/clusterName/subDomain`) land inside the subchart subtree and
  parameters outrank value files/valuesObject (C04 deviation-1), so injection-beats-mirror is the
  built-in transition safety. Rejected alternative: keep the mirror as the design (owner ruling +
  per-cluster facts duplicating annotation state in private files).
- 2027-01-01 · **C10 shape rulings** — injection UNCONDITIONAL in appset-charts.yaml (same class
  as the existing root params + :35 shared-storage), gated on the dev's root-schema census;
  fallback = consumer-allowlist `eq .appName` arms (k8s-monitoring.cluster.name :87-90 precedent)
  for any chart with a closed root schema. subDomain emitted only when set — needs a new
  generator-element field (hasKey discipline under missingkey=error). charts/base `version:` and
  all `baseChartVersion` pins stay unmoved by C10 (CI/renovate lanes).
- 2027-01-01 · **C10-b close-out row registered** (mirror-line removal, gate = base published +
  per-category pin advance + live parameter read-back; never remove a mirror pre-advance). Timing
  is the owner's open call — immediate-on-gate vs bundled hygiene pass.
- 2026-12-30 · **R4 composition adopted** — generic-k8s as a DEP-LESS SIBLING chart borrowed-with app-template (not a standalone re-renderer, not a loader/hybrid); borrow list = controllers/service/ingress/route/persistence-existingClaim/configMaps/secrets/rawResources; generic-k8s owns only the definition vocabulary, role switches, eso_provider leg, annotation composer (owner's can-it-do question answered: partial-yes, audit R4).
- 2026-12-30 · **Planning launched** — agent-plan on the complete EXPLORE.md (A-D) + RESEARCH.md (R1-R4) substrate, in-series rounds per owner directive; batched owner-question round scheduled at plan approval (LARGE test met ahead of evidence: 11 categories + charts + custom-values touched).
- 2026-12-30 · **Batched plan round answered (Q1-Q20)** — five owner rulings OVERTURN planner best-guesses: (1) app-template pin bump lands IN this ticket (new chunk scope, ~63 Chart.locks, hand-bump justified as explicit owner ask inside a feature PR); (2) grafana widget KEPT via auth.basic flip + server-admin user + grafana-homepage mint; (3) Keycloak redirect URIs = per-host /* wildcards; (4) calendar .ics source = WeKan `GET /api/boards/<boardId>/calendar.ics?authToken=<loginToken>` (route/board/token = new design leg + owner token mint); (5) weather ships BOTH open-metio AND openweathermap (key mint back on the owner list); (6) ESO topology = thin per-namespace SecretStores emitted by generic-k8s. Approval granted (Q20) subject to plan rework; planner relaunched with answers.
- 2026-12-30 · **Initial Deployment done; PR LIST opened with #702** — forge host now known from the PR's own read-back (git.spencerslab.com/CuratedForest/SpencersLab): close-out links use it; card-link host stays unresolved (no site-fact source for the WeKan UI host yet).
- 2026-12-31 · **Owner routing answers (post-C01):** (1) re-pins land via **lane-widening first** — grant `agent-dev` the test-path rows as its OWN change/PR (precedent cf-140 C02 "the owner widens the dev lane's grant", owner ruling 2026-11-25; compensating control: every review diffs `.rulesync/subagents/**` rows against authorizing rulings). No lane can run `rulesync generate` (ask-as-deny), so the widening itself is an owner/interactive leg — runbook posted on PR #702; the C01 re-pin commit then rides a fresh agent-dev launch from `chunks/C01-repin-hunks.md` items 1-5,7. (2) Evidence fixtures: **NO ACTION** (owner 2026-12-31) — the 5 llama-swap evidence arms ride this PR as designed-reds under owner attribution; no follow-up card, no in-ticket test wave. Standalone `dev`/`admin`/`agent-review` keep their test-read-only posture (contracts say so; reviewer never edits validations).
- 2026-12-31 · **Run continues around the owner leg** — C02 (generic-k8s, independent of C01's test arms) launches now; C03 follows; C01 flips to `awaiting-repins (owner leg)` then closes via review-chunk; C04 gates on C01+C02 being done.
- 2026-12-31 · **C03 DONE** (dev 482959275 + review APPROVED r1 + CI green on f9c950a5c: runs 4256/4257) — first chunk closed; card comment posted.
- 2026-12-31 · **Sibling run observed on the forge**: PR #698 / branch `ad-539-feat-generic-k8s-homepage` (card AD-539) carries the SAME ask (same Initial Deployment entry on the proxy-local homepage seat, chunks C01-C10, its own approved plan). Parallel attempts of one goal = owner/agent-fuser territory (fusion-plans law); this run holds AD-538 and its own branch; no cross-branch writes. Recorded for the owner's awareness; reconciliation is an explicit close-out option, never taken silently.
- 2026-12-30 · **C01 dev DONE (5237e5075); second-implementer slot used for the test-path re-pins** — agent-dev's lane hard-denies `edit tests/**` + `edit charts/**/tests/**` (measured rejection), so the mechanical re-pin commit routes to the standalone `dev` (AD-296 Q3 escape hatch: file edits + commit in one session; recorded here per the roster law). llama-swap evidence ruling: re-capture ONLY the arms the bump moves via the suite's own capture path; dated/frozen strata evidence and designed-reds stay untouched (never hand-edit evidence); if an arm's doctrine blocks that split, it returns NEEDS_INFO, not a silent rewrite.
- 2026-12-30 · **Pre-existing suite reds DEFERRED** (item-8 list: renovate rule-count drift, g3 pin-guard adjacency, ntfy/minuspod/image drifts, radiance retirement legs, designed-reds, warpgate census, llama-swap cf141/c15 arms) — not C01's, not this branch's concern (one branch, one concern); ride the close-out friction report with per-item follow-up options for the owner.
- 2026-12-31 · **C04 deviation-1 adopted as site law** — the hub seat receives `clusterName=proxy-local` as an APPSET HELM PARAMETER (parameters outrank custom-values; live Application read via readonly-proxy-local-kubernetes), so hub-vs-per-cluster form keys on **serviceName=proxy-local** at the chart, not on empty clusterName. C05 rollout: per-category custom-values app blocks carry `generic-k8s: {domain, clusterName[, subDomain]}`; the proxy-local hub block needs NOTHING extra; hub live-shape render reproduces today's host-guard bytes (no-drama upgrade holds).
- 2026-12-31 · **C05 dev-issuer gap routed to C06 (reversible, recorded)** — dev seat's OIDC issuer derives login.scifi.farm (nothing publishes it). Chosen fix shape: C06 adds `keycloak.host` to charts/homepage (default `login.<domain>` keeps hub bytes identical; dev block sets the real host explicitly) rather than reopening DONE+reviewed C04 or baking a per-seat env workaround into custom-values. Reviewer verifies hub-parity on the C06 render. C05's remaining carries (dev vault item confirmation, Dev.git mirror landing, gpu-ai/proxy-backup live checks) are owner/deploy-watch legs recorded in QUESTIONS.
- 2026-12-31 · **CI aislop security finding at 94489998f — false-positive class, config leg lands (reversible, precedent-cited)**: CI's security engine flagged 5 changed lines in custom-values/proxy-local/prod-values.yaml (:232/:243/:253 +2) as hardcoded-secret; the lines are `password: "{{HOMEPAGE_VAR_*}}"` PLACEHOLDERS (runtime ESO->env substitution; no secret bytes) — the identical class AD-385 Q3 already excluded for charts/*/templates/secret-*.yaml in .aislop/config.yml. Fix shape: add `custom-values/**` to that exclude list with a dated comment (the subtree is law-restricted to Bitwarden item UUIDs — pointers, never secrets; real values live in the vault). Why local passed clean: the local `ci --changes` scope differs from the CI run's origin/main view; recorded. Revert = one line if the owner prefers per-file pragmas or a narrower rule.
- 2026-12-31 · **C04 deviation-2 accepted** — HOMEPAGE_ALLOWED_HOSTS stays composed in app-template env (ConfigMap BASE + `$(POD_IP):3000`): envFrom values get no kubelet `$(VAR)` expansion; DOMAIN env entry dropped (no consumer); host-list order change is semantically inert (order-invariant list).
- 2026-12-31 · **CORRECTION — rulesync lane fact (C08 measured)** — `npx rulesync generate` runs UN-DENIED on the agent-dev lane (C08 executed it in-commit; `--check` clean), so the earlier "no lane can run rulesync generate" premise (line above, 2026-12-31) was over-broad. Consequence: **C09 is pipeline-executable** under the owner's grant ruling: (1) fresh agent-dev flips the three test-path deny rows in `.rulesync/subagents/agent-dev.md` + moves the agents-sync `permissions.md` matrix reference + `rulesync generate` + commits sources+mirrors together; (2) a SECOND fresh agent-dev (spawned after the definitions change — definitions load per spawn) lands the re-pin commit (C01-repin-hunks items 1-5,7 + C03 additions). Standing control (cf-140 C02): the grant commit's review diffs every `.rulesync/subagents/**` row change against this authorizing ruling; dev.md/admin.md/agent-review.md stay test-read-only (owner ruling named agent-dev only).
- 2027-01-01 · **C10 CLOSED — review r1 APPROVED; base-movement caught by the CI read and closed via the catch-up duty** — the post-review CI/PR read found main moved (60bae793f..2dfc71c6f: owner #713 repo-URL flip, #714 eso pins, #716 dropped the stale ad-521 homepage pin, #720/#721 blackbox fixes + ad-526 drop, release bumps) making PR #702 unmergeable with a one-file conflict. `agent-deploy` catch-up rebased all 66 branch commits onto 2dfc71c6f (conflict = the homepage revision line only; main's flips/pins adopted, our ad-538 pilot pin re-added — the Initial Deployment posture unchanged), full validation battery green on the rebased tree, own-ticket-branch force-with-lease push (ruled exception). Post-rebase shas: C10 code d851be1df, Initial Deployment 5e0e84c28, replan records 87d646b77 (subjects/trailers untouched; the PR body's per-chunk sha list predates the rebase — subjects are the stable identifiers). CI GREEN at final head bd2823169 (aislop 4384, rulesync 4386, containers lane 4385); PR mergeable:true. Law reinforced: the FINAL-head CI+mergeable read is what closes a chunk on the -pr lane, not the pre-push read — mid-flight base movement is routine on this repo's main (six owner PRs landed during C10 alone).
- 2027-01-01 · **POST-MERGE: owner merged #702 (squash 7a4954332, branch auto-deleted); main fan RED; fix rides new branch ad-538-bug-repo-add-file-guard** — the fan's build-charts cell dies at scripts/forgejo-helm-repo-add.sh: its scan accepts file:// dep rows but the shell guard carves only oci://, so `helm repo add generic-k8s file://../generic-k8s` runs and helm (no file:// repo handler) kills the cell (run 4394, owner-reported). This is the recorded post-merge file:// watch firing: the truth it revealed is that REGISTRATION is the wrong verb for sibling deps — dependency update + package (the very next steps, already proven hermetically) handle them; no CI-side design change is needed. RULINGS: (1) fix = extend the guard to carve file:// beside oci:// (awk scan unchanged, header why updated), dev implements, bundle-proof (tar listing of the packaged homepage tgz must show the generic-k8s tgz) is the review gate; (2) OWNER ruling 2027-01-01: the post-merge `revision:` set-back on services/proxy-local/prod/values.yaml charts: homepage RIDES the fix PR (branch deletion made the dead-ref tracking live), hub self-heals when it lands; (3) catch-up2 (main tip 2d2fb23e8, AD-530 #689) was in flight at merge time — redirected to validation-only; its reads under the new fan-out machinery (child-parity suite, behavior.sh, rulesync drift check across the #689+C08 merged rules) are consumed as review input for this fix, not replayed. Card re-claimed (ea40873f), Review→Executing; Finished stays human-owned.
- 2027-01-01 · **LAYER 2 — file:// SIBLING PINS BECOME FLOOR-RANGES (owner-reported fan fix, branch ad-538-bug-sibling-pin-range)** — #724 merged (b2d584418) and the next fan proved the guard fixed its class (cells reach dep handling) but homepage died at CREDIT: `can't get a valid version for 1 subchart(s) generic-k8s (file://../generic-k8s, 2026.12.1)` — the per-object credit fan had bumped charts/generic-k8s -> 2027.1.1 (b001f4190) and the credit leg resets to the moved remote tip, where an EXACT sibling pin is unsatisfiable by construction. DESIGN FLAW ADOPTED, not a CI bug: the generic-k8s Chart.yaml consumer law said "at the same pin"; under independent calendar ledgers that couples every future sibling bump to a guaranteed consumer-cell red and blocks the whole publisher (all-cells law). LAW CORRECTED: file:// same-repo siblings pin FLOOR-RANGE (`>=<first-publish>`), Chart.lock heals per credit as usual; app-template's strict repo-wide pin + renovate tracking stay per the Q1 ruling (different class: registry dep, uniform sweep); the sibling-law comment + generic-k8s.md pattern doc are corrected in the same commit. The class fence (scratch pair at a 2099 sibling version stays green; exact-pin control dies with the CI error shape) is the review gate. Sequencing note: merging this unblocks the backlog of credited-but-unpublished 2027.1.x charts (base/generic-k8s among them) at the NEXT fan — recovery law, no state surgery.

