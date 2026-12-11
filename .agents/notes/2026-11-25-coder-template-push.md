# Coder template push — operator runbook (AD-56)

Every command in this file is **human-executed**: this repo never applies
to a cluster (AGENTS.md law — ArgoCD is the sole apply surface), and the
pipeline never mints or authenticates: the workflow's only Coder verb is
the push itself, while the mints and the read-only checks are operator
legs (the plan's "Human-owned list", UA1–UA5). Background lives in the
ticket folder
`.agents/plans/2026/2026-11-cf-56-feat-forgejo-coder-template-pipeline/`
(plan of record; `DECISIONS.md` — the 2026-11-25 batched round answered
every OQ, and the 2026-11-26 round 2 ruled the fan shape, so the
postures in §9 are those answers, not open questions).

## 1. What this is / what it is not

- **Is**: `.forgejo/workflows/push-coder-template.yaml` — the sixth
  `.forgejo/workflows/` file (file renamed 2026-12-10 into the push-*
  sidebar grouping; the lane, its scripts and its display name are
  unchanged) — driving per-template `coder templates
  push` calls (`scripts/coder-template-push.sh`) for the changed template
  dirs under `charts/coder/coder-templates/` (the detect gate is
  `scripts/coder-template-detect.sh`), publishing a new active version to
  the Coder instance hosted by the executing Forgejo instance. The
  endpoint comes from the instance-side repo var `CODER_URL`, the token
  from the repo secret `CODER_SESSION_TOKEN` (the OQ5-minimal vault:
  exactly one var + one secret per instance) — the card's ask: the
  endpoint from a variable, the token from the vault.
- **The two Coder instances and their Forgejo hosts** (per-instance
  vault placement — the workflow file is identical-safe to host on both,
  the instance-side placement is what this runbook documents):

  | instance | Coder host | executing Forgejo | vault placement |
  |---|---|---|---|
  | dev | `https://coder.dev.scifi.farm` | the dev instance (git.scifi.farm) | repo var `CODER_URL` + repo secret `CODER_SESSION_TOKEN` on the dev repo |
  | prod-stage | `https://coder.spencerslab.com` | the infra/prod-stage instance (git.spencerslab.com) | the same var + secret on that repo |

  Each executing instance pushes every changed template to its own Coder
  (OQ1). The dev Coder hosts the `kubernetes-hardened` template's home
  (its git-auth secrets live there); the gpu Coder the `kubernetes` one
  (the legacy template is managed against it) — but the pipeline does
  not filter by affinity: every changed template goes to every
  configured instance (OQ1: each instance pushes every changed template
  to its own).
- **The guard arithmetic (narrow on unset)**: every job guards on
  `if: contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')` —
  `ROLE` is the AGENTS.md hard-rule membership variable (a repo-scoped
  comma list without spaces over `{dev, prod}`); `contains()` is a
  case-insensitive substring that never errors on a hand-typed value,
  where a guard expression that errors fails the job while a false one
  only skips it. Unlike `build-containers.yaml` (widens on unset), an
  unset `ROLE` renders empty and fires nothing here on purpose: this
  pipeline publishes to an external service, so it must never fire
  unconfigured (the `build-charts.yaml` fail-safe class). Rollback is the
  same arithmetic in reverse (§10).
- **The value-var-free posture (OQ5)**: the script passes no `--var` of
  any kind — no `CODER_USE_KUBECONFIG` value var, no value env of any
  kind. Template input values ride the auto-loaded `terraform.tfvars`
  (the GitOps single source of truth, including the three version pins
  in `kubernetes/terraform.tfvars`) + the `main.tf` defaults, including
  `namespace = "default"` — added to both templates' tfvars by C02 and
  verified on both instances (both coderd releases sit in `default`; the
  gpu `dev-shared` PVC carries no namespace key → `default`; the dev
  git-auth secrets `github-pat`/`forgejo-token` are in `default` — the
  hardened template's own header requirement). `--ignore-lockfile` is
  pinned in the push script because neither template dir ships a
  `.terraform.lock.hcl`; a lockfile appearing later changes nothing (the
  flag is a no-op then, dropping it would re-noise the log).
- **The SEQUENCING consequence of the OQ3 ruling (owner: bake the Coder
  CLI into `containers/forgejo-runner`)**: the runner image rebuild (the
  merge's `build-containers.yaml` fire (the `main-sync` fan call)
  publishes the new calendar tag) AND the hand-bumped chart label pin
  (UA3) must land BEFORE the first template push fires. A first fire on
  the pre-bake image dies at the diag's plain `coder version` call with
  `command not found: coder` — that is the sequencing state, loud by
  design (the D43 class), not a pipeline bug.

## 2. Trigger and exit posture (nothing to create)

No webhook to add and nothing to enable — the jobs are the mechanism:

- Triggers: `workflow_call` — main-sync.yaml's prod-main fan calls the
  workflow (the fan entry, `main-sync.yaml:214-242`; the call forwards
  nothing — no `with:` inputs, no path gate at the call site — so
  path filtering lives in the per-object ledger diff (§3) instead. Since the
  owner ruling 2026-12-05 that fan entry carries `needs: build-containers`,
  so a fan fire pushes only after the images these templates reference are
  published; the dispatch hatch is a standalone fire and waits on nothing) — plus
  `workflow_dispatch` with the `select` escape-hatch input (an empty
  list pushes nothing — the `build-containers.yaml` shape; the input was
  `templates` before cf-159 C07 unified the family name, D21/D26). No push arm
  (it retired with the C15 re-aim) and no PR leg: fork heads carry
  empty secrets and a read-only token, and a PR push would mint an
  active template version — every push mints one.
- Guard: `if: contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')`
  on both jobs — an unset `ROLE` or a value matching neither member fires
  nothing (narrow on unset, the fail-safe class for external-service
  publishes). The dev-side reach rides the dispatch arm: the fan fires
  only on the prod-stage instance, so a dev-instance dispatch is how the
  dev Coder gets its pushes (§3, stated loud there).
- The detect job (`fetch-depth: 0` checkout — the derive-latest walk
  peels each template's newest state tag, which needs the full history —
  the V-6-1 shallow-clone law) runs
  `scripts/coder-template-detect.sh detect` — the per-object derive-latest
  law: each template's base is the commit its own newest
  `templates/<name>/<20yy.M.N>` state tag peels at (the tag grammar and
  the walks live in the shared `scripts/forgejo-tag-state.sh` helper —
  the ONE home of the tag law, D68); an untagged template takes the tree
  fallback (the first fire includes it — D69). The detect step carries
  EXACTLY three env accessors (event name + the two payload endpoints) —
  the verdict echo names those endpoints — and feeds the `push` job's
  `fail-fast: false` matrix over
  `fromJSON(needs.detect-changes.outputs.changed-templates)`; a
  ledger-clean fire is the designed sentinel RUN (one ["none"] cell —
  D52), with the empty-set verdict the detect step's, ledger-aware: on
  the no-op endpoints echo (`before == sha`) and on the fan's empty
  payload the ledger-clean fire reads as one plain info line — verified
  empty, nothing was missed — while a real empty `before..sha` range
  WARNS (the anomaly class), and any dispatch stays silent (the select
  gate owns it).
- The vault is mapped into the push job's `env` block ONLY —
  `CODER_URL` + `CODER_SESSION_TOKEN` — never interpolated into the run
  body or argv (the `argocd-fanout.py` doctrine); the script hands the
  token to the coder CLI as the environment variable only.
- Exit posture (the `main-sync.yaml` unset-vault class): an
  unconfigured instance (the var or the secret absent) warn-and-skip
  skips green per template — the script prints the missing key to a
  `::warning::` line and exits 0, designed, not an incident. A
  configured auth failure — a 401 from a stale or revoked token — fails
  the template's matrix cell red (loud by design); the warn-and-skip
  green is the unconfigured state only. Per-template isolation: one
  template's 401 does not cancel its siblings (fail-fast: false). A RED
  coder leg holds only its own ledger credit: it mints no state tags
  (§3), and no fan aggregate exists for it to block — main-sync's
  advance job was deleted 2026-12-04 (C28/D81), so no sibling leg
  waits on this lane (§9 states the coupling's retirement).
- The jobs run on the lab's job image exactly as today (`runs-on:
  ubuntu-24.04`, no `container:` field — the five non-renovate
  workflows' shape; the `renovate.yaml` container: job is the sole
  deviation, one tool with no upstream-lab fit); the Coder CLI is the
  forgejo-runner bake (C01) behind the label the label routes to, and
  the diag's plain `coder version` call is the toolchain check (D43).

## 3. The ledger story (the fan shape — per-object state tags, minted on the green push)

The lane's build state is the per-object state-tag ledger: every
template carries its own `templates/<name>/<20yy.M.N>` tags and
derive-latest reads each template's newest tag to derive its base — the
tags ride the repo (every clone and every checkout sees the same
ledger), so no aggregate ref of any kind is read or written here. The
mint is the ledger's only writer and it rides the green push: the push
job's last step mints each pushed template's state tag at the event sha
through `scripts/forgejo-tag-state.sh`; a red leg mints NOTHING — its
templates stay lagging and the next fan re-covers them (the re-cover
coupling, §9). The fan carries no aggregate: main-sync's advance job
and the all-green needs-gate it carried over the three builders
(build-containers, build-charts, push-coder-templates) were deleted
2026-12-04 (C28/D81) — the per-object tag ledgers are the only CI
build state, so there is no shared pointer to advance and nothing a
red leg can block upstream (the non-FF refusal law retired with its
writer). main-sync's surviving sync gates are its two push-argocd calls —
the EARLY push-argocd builder-wait on the chart release (build-charts,
green-or-skipped) and the LATE push-argocd-release on BOTH release builders
(build-containers + build-charts, green-or-skipped; owner ruling 2026-12-11
and its same-day correction) — and
this lane sits outside both by design — the fleet release does not
hold over an external-service publish. This workflow itself carries no
bootstrap verb and no aggregate writer of any kind: the green-push
mint is its only state write. The ledger is per-instance-repo: the fan
runs on the PROD-STAGE instance, so the ledger it reads and mints is
that instance's repo's tags; the dev instance's dispatch rides the DEV
repo's own ledger (its main-sync guard is false, so the fan never fires
there). No new secret: the ledger push rides the job's checkout
credential — `FORGE_PUSH_TOKEN` is never a key in this workflow (the
vault stays exactly one var + one secret per instance).

Pre-state: an untagged template has an empty lineage — the tree fallback
includes it in the first fire and that fire's mint seeds its ledger
(D69/D78), so the very first fan covers every template; no bootstrap
announce exists or is needed. No full-fleet legs otherwise: the
templates are already live on both Coders, so nothing fleet-side has to
be minted.

**The dev-side dispatch leg, stated loud (the stranding consequence,
ruled-accepted).** The fan runs on the PROD-STAGE instance only — the
dev Coder is NOT auto-covered. HOW: a `workflow_dispatch` on the dev
instance (git.scifi.farm) with the `select` input naming the
template(s) to push (an empty list pushes nothing — the designed no-op).
WHEN: post-merge (the migration catch-up — the UA5 dispatch) and on
every template edit that must reach the dev Coder before the next manual
dispatch. AND: the mint rides the GREEN PUSH, not the event kind — a
dev-side dispatch that pushes mints state tags on the DEV repo's ledger
exactly like a fan fire does; main-sync never fires there (its guard is
false on the dev instance), and no fan aggregate exists to couple the
two repos (C28/D81 deleted it 2026-12-04). A dev-side dispatch and
the next fan
fire are independent of each other's ledger state.

## 4. UA1 — Mint the dev-Coder token + place the dev vault (human-executed)

For the dev Coder at `https://coder.dev.scifi.farm`, on the dev Forgejo
instance (git.scifi.farm):

1. Give the token a non-Owner owner before minting it (owner ruling
   2026-12-05). Coder caps every token whose OWNER holds the Owner role at
   `CODER_MAX_ADMIN_TOKEN_LIFETIME` — 168h, 7 days, by default — and
   refuses an over-cap mint with a 400 rather than clamping it, so a token
   minted as an operator's own Owner account cannot be given a CI lifetime
   at all: it dies in a week and the lane 401s weekly. The cap keys on the
   token owner's roles (coder v2.39.5 `codersdk/deployment.go` and
   `coderd/apikey.go` `getMaxTokenLifetime`), so the fix is the owner and
   not the flag. In the Coder UI: Users → Create User → `ci` (a service
   account nobody logs into), then grant it the role that administers
   templates (Template Admin). A non-Owner role sits under
   `CODER_MAX_TOKEN_LIFETIME` — 100 years by default — so the year-long
   mint below lands. Then mint, named after its consumer:

   ```bash
   # human-executed — UA1: mint the dev-Coder CI token as the non-Owner ci
   # user (owner ruling 2026-12-05). coder login runs as the operator: only
   # an Owner may mint for another user. --lifetime takes Go units plus d
   # and y (365d, 1y); no --never-expire flag exists, and a mint that omits
   # --lifetime lands on CODER_DEFAULT_TOKEN_LIFETIME, 168h.
   export CODER_URL=https://coder.dev.scifi.farm
   coder login
   coder tokens create --user ci --name forgejo-coder-template-push --lifetime 1y
   ```

   Optional hardening, unverified: narrowing the token with `--scope`
   (template read + template write + user read). Neither the flag's grammar
   on this server nor the scope a `templates push` actually needs is
   verified here — a first fire that 403s on a narrowed token says the scope
   set is too small, and the re-mint then drops the narrowing.

2. Place the vault on the dev repo (Settings → Actions): the repo secret
   `CODER_SESSION_TOKEN` = the minted token; the repo var `CODER_URL` =
   `https://coder.dev.scifi.farm`. Confirm the instance's `ROLE` var
   contains `dev` (the guard arithmetic, §1) — a value matching neither
   member leaves the pipeline silent on that instance.

## 5. UA2 — Mint the gpu-Coder token + place the prod-stage vault (human-executed)

The same two steps for the gpu Coder at `https://coder.spencerslab.com`,
on the infra/prod-stage Forgejo instance (git.spencerslab.com):

1. Create the `ci` user on THIS instance's user database first (each Coder
   carries its own users; the dev one is not this one) and give it the
   Template Admin role — the non-Owner owner is what makes a year-long mint
   legal here, since an Owner-owned token is capped at
   `CODER_MAX_ADMIN_TOKEN_LIFETIME` (168h) and an over-cap mint is a 400,
   not a clamp (owner ruling 2026-12-05). Then mint, named after its
   consumer:

   ```bash
   # human-executed — UA2: mint the gpu-Coder CI token as the non-Owner ci
   # user (owner ruling 2026-12-05). coder login runs as the operator: only
   # an Owner may mint for another user. Omitting --lifetime would land the
   # token on CODER_DEFAULT_TOKEN_LIFETIME, 168h.
   export CODER_URL=https://coder.spencerslab.com
   coder login
   coder tokens create --user ci --name forgejo-coder-template-push --lifetime 1y
   ```

   The `--scope` narrowing of §4 is optional here too, with the same
   unverified status.

2. Place the vault on the prod-stage repo (Settings → Actions): the repo
   secret `CODER_SESSION_TOKEN` = the minted token; the repo var
   `CODER_URL` = `https://coder.spencerslab.com`. Confirm the instance's
   `ROLE` var contains `prod` (the guard arithmetic, §1).

Until both vaults are placed, every fire warn-and-skip skips green per
template — designed, not an incident.

## 6. UA3 — Verify the published runner tag + hand-bump the chart label pin (human-executed)

The OQ3 ruling's bake lives in `containers/forgejo-runner`; the merge's
`build-containers.yaml` fire (the `main-sync` fan call) publishes the
new `forgejo-runner` calendar tag (dual: ghcr + the executing instance's
own registry — the dev-role builds only mint `pr-*` tags, so the dev
registry's copy is manual, the chart's own comment). The runner's chart
label pin is the routing law: the labels are how jobs route, no renovate
manager reads these lines (the chart's own comment: the pins are
immutable calendar tags, a wrong pin fails loudly as a pull error), so
the bump is manual — the AGENTS.md law.

**Landed (2026-11-27, AD-56 C05):** the post-merge fan minted
`26.11.5` — layer-verified on the instance registry (it carries
`/usr/local/bin/coder`, 355,623,074 B, the AD-56 C01 bake; built
2026-11-27 03:52; `latest` and `main` point at it; `26.11.2`–`4` are
pre-bake re-mints of the same manifest — the skill's "check that the
newest is YOURS" warning materialized, so the merge's own build is
`26.11.5`, not the walk-predicted `26.11.2`). The pin sites moved
together in C05 (chart default + the dev slice, the `ubuntu-22.04`
line untouched in both); the ghcr-side confirmation (step 1) and the
dev-registry push (step 2) remain owner legs.

1. Verify the new calendar tag is published — the `yy.mm.N` past the
   pin the bump outranks, confirming it is the merge's own build (a
   build that predates the merge you ship can already occupy a higher
   N, the container-creation skill's warning). Do NOT enumerate with an
   untagged `docker buildx imagetools inspect` — untagged, it resolves
   `:latest` (a rolling tag every main build repoints) and lists
   nothing (the skill's explicit warning). The ghcr-side read: the
   pull-scoped-token shape (`GET https://ghcr.io/token?scope=repository:ownyourio/forgejo-runner:pull`
   + `GET https://ghcr.io/v2/ownyourio/forgejo-runner/tags/list`) no
   longer answers as of 2026-11-27 (it 401s for this package while the
   control package answers) — the ghcr-side confirmation is the owner's
   UI leg. The instance registry answers an anonymous realm-JWT (a bare
   curl 401s — mint the JWT first):

   ```bash
   # human-executed — UA3: verify the new calendar tag on the instance
   # registry (the anonymous realm-JWT flow — a bare curl 401s; the
   # ghcr token flow 401s as of 2026-11-27, the owner's UI leg;
   # untagged imagetools inspect resolves :latest and lists nothing —
   # the skill's warning)
   tag=26.11.5   # the merge fan's own build (C05 landed) — confirm it is the merge's own build
   token=$(curl -fsS "https://git.spencerslab.com/v2/token?service=container_registry&scope=repository:curatedforest/forgejo-runner:pull" | jq -r .token)
   curl -fsS -o /dev/null -w 'instance-registry %{http_code}\n' -H "Authorization: Bearer $token" "https://git.spencerslab.com/v2/curatedforest/forgejo-runner/manifests/$tag"
   ```

2. Push the same new tag to the dev registry (git.scifi.farm) — the dev
   slice's pin rides it and the dev role's builds never mint calendar
   tags, so an unpushed registry copy freezes that site's runner on the
   old immutable tag forever, silently (the chart's own comment: a site
   or a registry left behind rides its old immutable tag forever). As
   of 2026-11-27 the package is absent there (NAME_UNKNOWN — absent or
   anonymous-invisible), so the 26.11.5 copy is this leg's
   precondition. The dev side is doubly inert until both preconditions
   land: the dev cluster carries no runner workload (the appset entry is
   present and default-enabled, the slice says `replicas: 10`; the
   cause is not visible at agent tier), so the OQ10 dev-side dispatch
   leg (§3, UA5 step 2) has no runner to run on either.

3. Hand-bump the pin sites to the new tag, together: the four act-24.04-family label lines in `charts/forgejo-runner/values.yaml` AND the dev slice's own four label lines in `services/dev/prod/values.yaml` (`forgejo-runner-dev.runner.labels`) — Helm replaces label lists wholesale, so the dev site's list moves with the chart default (the chart's own comment). No renovate lane reads these pins — the bump is by hand, this is the AGENTS.md law. C05 landed the `:26.11.1` → `:26.11.5` move on both sites (the `ubuntu-22.04` line stayed put in both).

4. ArgoCD syncs the runner releases (the sole apply surface — nothing
   here touches a cluster directly). Only after the runner pods run the
   new image may a template push fire; the UA4 watch is the proof.

## 7. UA4 — First-fire watch (human-executed)

1. Fire the first push on purpose: a `workflow_dispatch` run with the
   `select` input naming one template (or a template edit on main).
   Watch the run log: the detect job's endpoints line, then the push
   job's diag — `ROLE`, event, `coder version` (the toolchain check: a
   pre-bake image dies here, the §1 sequencing state).
2. Verify auth + the new active version, per instance (human-executed;
   the token from the instance's vault secret — never argv):

   ```bash
   # human-executed — UA4: verify auth, then confirm the new active
   # version (the token from the instance's repo secret — never argv)
   export CODER_URL=https://coder.dev.scifi.farm
   export CODER_SESSION_TOKEN=<the instance's minted token>
   coder whoami
   coder templates versions list kubernetes
   ```

   (The prod-stage instance: the same two commands against
   `https://coder.spencerslab.com`; or the Coder UI — Templates →
   `<template>` → Versions: the new version active, named by the short
   sha, message `forgejo <event> <sha>`.)
3. Watch the egress assumption: the runner→coder-host API call is the
   watched assumption (the runner's egress lane has a history of
   targeted upstream filters, the D33 class); a red 401/network
   failure is loud by design — if the call cannot reach the host, the
   owner opens the lane, the pipeline is not at fault.
4. If the instance was still unconfigured, the run log carries the
   warn-and-skip lines (the script's `::warning::` naming the missing
   key, exit 0 green) — the designed state until the vault is placed.

## 8. UA5 — The fan-shape migration leg (human-executed)

The fan shape changes when the push arm retired; this leg closes the
migration:

1. Watch the first `main-sync` fan fire (a prod-main push on the
   prod-stage instance) and verify the `push-coder-templates` called job
   comes back GREEN: the called run's detect job carries the endpoints
   line (event + the two payload endpoints), the changed-set verdict
   (the verified-empty info line when every template sits at its derived
   base — green, it never blocks anything), and the push job's `coder
   version` toolchain check plus the whoami-class auth (the §7 step-2
   shape). A green called job means the prod-stage Coder is
   auto-covered from the first green fan; the mint step's green mint is
   what seeds each pushed template's `templates/<name>/<20yy.M.N>`
   ledger (the first fire covers every untagged template — D69).
2. Run the post-merge DEV-SIDE `workflow_dispatch` on the dev instance
   (git.scifi.farm) with the `select` input naming the template(s) to
   push — the fan never reaches the dev instance (§3), so this dispatch
   catches the dev Coder up to the tree state. The dispatch mints on the
   DEV repo's own ledger (§3) — independent of the prod-stage repo's
   ledger state: the per-object tags are per-repo, and the aggregate
   main-sync once advanced was deleted at C28/D81 (2026-12-04).

   ```
   # human-executed — UA5 (owner runs): the dispatch is the Forgejo UI
   # action — Actions → Deploy Coder templates → Run workflow → the
   # select input names the template(s) to push (an empty list pushes
   # nothing — the designed no-op). Then watch the run log the §7 way:
   # the detect endpoints line, the push job's coder version check, and
   # the whoami-class auth.
   ```

## 9. Ruled postures (the answers, not open questions)

The 2026-11-25 batched round answered every OQ and the 2026-11-26
round 2 ruled the fan shape (OQ10–OQ14); these are those answers,
stated as answers:

- **A 401 is red.** A configured auth failure (a stale or revoked token)
  fails the template's matrix cell red — loud by design; the
  warn-and-skip green is the unconfigured state only, and the two states
  must read differently in the log, and they do.
- **Unconfigured = warn-and-skip green (per template).** An absent var
  or secret is a designed skip: the script names the missing key on a
  `::warning::` line and exits 0 (the `main-sync.yaml` unset-vault
  posture).
- **Per-template isolation.** The `fail-fast: false` matrix: one
  template's red does not cancel its siblings' pushes.
- **Tokens ride a non-Owner `ci` user, minted `--lifetime 1y` (OQ6; owner
  ruling 2026-12-05).** A mint without `--lifetime` lands on the server's
  `CODER_DEFAULT_TOKEN_LIFETIME` = 168h, and any token whose owner holds the
  Owner role is capped at `CODER_MAX_ADMIN_TOKEN_LIFETIME` = 168h — 7 days —
  with an over-cap mint refused by a 400 rather than clamped. An
  Owner-minted CI token therefore dies weekly and the lane 401s weekly. The
  cap keys on the token owner's roles, so the CI token belongs to a non-Owner
  `ci` user (UA1/UA2), whose cap is `CODER_MAX_TOKEN_LIFETIME` — 100 years by
  default — where a 1-year mint lands. Rotation is the same move: re-mint as
  that user and overwrite the vault secret, the next run uses the new token
  immediately.
- **`--ignore-lockfile` is pinned (no lockfile shipped).** Neither
  template dir ships a `.terraform.lock.hcl`; the flag is a no-op if a
  lockfile appears later, so it stays.
- **The `--default-ttl 168h` edit stays user-owned (OQ7): the pipeline does not re-assert it** — the 2026-10-19 fusion plan's user edit is a separate `coder templates edit` action, a push does not reset template-level settings, and nothing in this pipeline re-asserts the default-TTL.
- **Template deletion and rename are user-owned (OQ9).** Server-side `coder templates delete` (a rename is a delete + a re-push under the new name) are operator actions: the pipeline pushes tree names only and mirrors neither — a server-side rename or deletion never fires it.
- **No `--var` ever; values ride the in-repo tfvars (OQ5).** The single
  residual mechanism, documented as an answer: if an instance's
  workspace namespace ever diverges from coderd's, the whole fix is one
  `--var namespace=...` fed from one instance-side var, added to the
  push script — a documented residual mechanism, not an open question.
- **The runner→coder-host egress is the watched assumption.** The runner
  egress lane has a history of targeted upstream filters (the D33 class,
  `get.helm.sh`); a red 401/network failure at push time is loud by
  design, UA4's watch covers it.
- **The runner image + the label pin are the sequencing legs (OQ3).**
  The merge's `build-containers.yaml` fire (the `main-sync` fan call)
  plus the UA3 hand-bumped pin must land before the first push — a
  first-fire `command not found: coder` is that sequencing state, not a
  pipeline bug.
- **The re-run law shifted to verify, not re-mint (the ledger shape).**
  A re-fire of a fully succeeded fan (main-sync's no-input dispatch
  re-fires the whole fan — the legitimate re-cover mechanism) re-walks
  the ledger with every template already at its derived base ⇒ the
  verified-empty info-exit: it is a VERIFY, not a re-mint — no version
  re-minted, the Coder version list stays put (the versions are
  user-visible on the Coder servers: a re-fire no longer gains a
  duplicate active version).
  Failure-class re-fires keep the old behavior exactly — re-cover: the
  lagging ledger stayed put, so the same full set re-pushed, succeeded
  legs included.
- **The stale-queued over-push is churn, not a correctness loss.** A
  queued run that over-runs the current ledger re-pushes the range's
  templates — a re-minted version with `--activate` re-pointing ACTIVE
  at the stale run's checked-out content; a partial-failure re-fire
  re-pushes every template in the range (churn on the Coder version
  list, no correctness loss). The FIFO queue serializes per pod: the 10-poller-pod × capacity-1
  runner (D57) + `cancel-in-progress: false` make the race vanish by that
  serialization, and the ledger never rewinds —
  the state tags are immutable and every mint moves an object forward
  only (git-enforced: a tag object is created once and never moved).
- **The re-cover coupling (retired with the aggregate — C28/D81,
  2026-12-04).** The ruled coupling lost its mechanism: main-sync's
  advance job and the aggregate it advanced are gone, so a RED coder leg
  holds its own ledger credit and blocks nothing — there is no aggregate
  to block, and main-sync's surviving sync gates (the push-argocd
  early/late builder-wait pair) deliberately exclude this lane. A red SIBLING
  blocks this lane nothing either. The next fan re-covers all three
  domains from their own per-object ledgers: a lagging object re-pushes,
  an object sitting at its derived base verifies empty — no re-mint, no
  version churn — so a build a run lost re-credits on the next fan by
  construction. The retirement is harmless by that same ledger law,
  stated, not assumed.

## 10. Rollback

1. **Instant (no git):** delete — or overwrite with empty — the
   instance's repo secret `CODER_SESSION_TOKEN` (or unset the repo var
   `CODER_URL`): the next fire warn-and-skip skips green per template,
   and the script's `::warning::` line naming the missing key is the
   proof-of-unset. The instance reverts to manual template pushes, as
   before the ticket.
2. **The guard flip:** flip the instance's `ROLE` word out of the guard
   (remove the `dev`/`prod` membership): the jobs skip without firing,
   and the var + secret may stay in place for a later re-activation.
3. **Server-side:** when the pipeline is retired, remove the minted
   token (`coder tokens remove`, the mint name from UA1/UA2); while it
   lives, rotation is the same move — re-mint and overwrite the vault
   secret, the next run uses the new token immediately (no refresh
   window, no pod restart).

State plainly: nothing else changes anywhere — the template tree layout,
the tfvars, the chart, and the ArgoCD wiring are untouched by
rollback; a rolled-back instance simply stops receiving pipeline pushes,
and its last active template version stays active (a push only ever
added versions; rollback removes none).
