# 2026-12-09 chore: retire GitHub Actions runs; dynamic push destinations

Owner ruling 2026-12-09, two phases landing as two PRs (the GitHub Actions
budget is exhausted NOW, so PR-1 goes first and PR-2 rebases onto whatever
main has once PR-1 lands).

## PR-1 — retire-github-actions

Stop every GitHub-side workflow run while keeping the mirror-push (and the
whole Forgejo build/publish fleet) unaffected.

1. `git mv .github .github_old` — GitHub discovers and schedules workflows
   only from `.github/workflows/`, so the rename is the entire budget stop.
   `.github/` held ONLY `workflows/` (8 files): no dependabot config, no
   CODEOWNERS, no ISSUE_TEMPLATE — nothing else becomes inert. `.github_old/
   README.md` records the retirement; contents stay byte-identical.
2. Migrate the two still-useful gates to Forgejo-native CI:
   `.forgejo/workflows/rulesync.yaml` (`npx rulesync@37.0.0 generate
   --check`) and `.forgejo/workflows/aislop.yaml` (`npx aislop@0.20.0 ci
   --changes --base origin/main --human`, fetch-depth 0 + explicit
   `origin/main` refetch). Trigger `pull_request` only — mirroring the
   GitHub originals. Runner decision: plain `runs-on: ubuntu-24.04` lab
   job, NOT a `container:` job — the act-24.04-family job image behind the
   label (containers/forgejo-runner) inherits node 20+24 per its own
   Dockerfile inventory line and the forgejo-runner suite t6 fence, so npx
   resolves with no image pull; renovate.yaml stays the family's only
   container: precedent (its justification is a tool with no lab fit).
   setup-node is not used: the actions mirror's inventory beyond
   actions/checkout is unproven (family law). No ROLE guard: read-only
   checks, harmless on either instance.
3. Fence re-pins (one commit set with the moves): forgejo-ci-surface t1
   eight -> TEN + t2 re-keyed to the `.github_old` archive with a `.github`
   absence pin; aislop-pin-parity WORKFLOW -> the Forgejo copy;
   forgejo-build-containers GHB/t16-walk/x4 -> archive paths;
   amd-gpu-naming n5 -> archived copy (bytes unchanged); cf178-pr-lane P10
   dirs + control-1 source -> `.forgejo/workflows/rulesync.yaml`; the three
   agent-board-coord scope unions + the agents-md section-walk allowed set
   take dated era admits. Two pre-existing suite reds surfaced while the
   sweep ran end-to-end (the suite had been aborting at its t4 leg on main):
   ci-surface t4 (seaweedfs spec stale docker-build claims) and t7 (the
   `publishes DUAL` literal died in 66abe3c74's chart-clause rewrite) —
   both re-pinned to current truth; the t8 regex got a lookbehind so real
   file names ending `-release.yaml` (actualbudget's SSO template) stop
   matching the banned workflow-file token.
4. Doc truth: `.rulesync/rules/00-comments-and-slop.md` (aislop CI home),
   `overview.md` (both docker-build sentences: path + no-longer-schedulable),
   `pipeline-push-pr` skill, `container-creation` SKILL.md, the seaweedfs
   mcp-server-spec CI bullets; `rulesync generate` re-emits AGENTS.md + the
   mirror (sources + generated in one commit). The "GitHub learns the bumps
   via main-sync" chart story stays true untouched.

## PR-2 — mirror-push-destinations (REWORKED per owner ruling 2026-12-09)

The first attempt (`dynamic-push-destinations`, PR #210, fixed
`PUSH_<DEST>_DISABLED` vars) was REJECTED: the owner ruled for FULL
mirror-style dynamism — destinations as DATA enumerated from a variable
namespace exactly the way `push-mirrors.yaml` enumerates
`MIRROR_PUSH_<NAME>_*`, per-destination TOKEN secrets included. PR #210 is
superseded by PR #212 (branch `mirror-push-destinations`); its fixed-name
grammar is dead. PR #212 MERGED; owner ruling 2026-12-10 then renamed the
two namespaces to `PUSH_CONTAINER_<NAME>_*` / `PUSH_CHART_<NAME>_*` (PUSH
first, sibling of `MIRROR_PUSH_*`) — pure word-order rename, semantics
byte-identical (grammar, alphabetical order with the ZFORGE-style caveat
for keeping ghcr first, bootstrap rule, bare-true DISABLED law); rides as
its own follow-up branch/PR.

- The bridge (byte-shape copied from `push-mirrors.yaml:131-164`): a filter
  step receives `${{ toJSON(vars) }}` + `${{ toJSON(secrets) }}`, ONE regex
  selects the lane family (`PUSH_CONTAINER_(.+)_(REGISTRY|USER|TOKEN|AUTH|
  DISABLED)$` / `PUSH_CHART_(.+)_(TYPE|REGISTRY|OWNER|REPO|NAMESPACE|HOST|
  TOKEN|DISABLED)$`) into a `chmod 0o600` flat pairs file under RUNNER_TEMP;
  only the key count echoes; downstream steps receive only the file path.
- The fan-out lives in `scripts/container-push-fleet.sh` /
  `scripts/chart-push-fleet.sh` (mirror-push.sh law: segment regex
  `^[A-Z0-9](_?[A-Z0-9])*$`, display = `tr 'A-Z_' 'a-z-'`, collect-all
  violations -> one aggregate die, attempt-ALL + aggregate exit, per-leg
  `dest=… result=…` audit + summary line, scrub() before echoing failures,
  `set -f`). `<NAME>_DISABLED` = bare `true` only.
- Two-form REGISTRY (mirror law): scheme-less registry base (or an absolute
  https:// URL for the chart helm legs) or the keyword `forge` = this
  instance's `<host>/curatedforest` resolved from the runner-injected
  server URL — never a repo literal.
- Bootstrap: ZERO names configured => the lanes' BUILT-IN pair runs
  byte-identically (containers: ghcr.io/ownyourio + <host>/curatedforest on
  PUSH_TOKEN_GH/FORGE_PUSH_TOKEN; charts: GitHub Releases+gh-pages on
  PUSH_URL_GH/CR_TOKEN + the instance registry on FORGE_PUSH_TOKEN). Once
  ANY name is configured the enumeration IS the destination set, legs in
  delivered (alphabetical) order; zero ENABLED destinations with real work
  dies RED (containers: at resolve, before the build; charts: at Derive,
  over the credited set — the publisher alone cannot know what was credited).
- Order doctrine: built-in keeps ghcr-first (the half-failure gap stays on
  the unpinned forge line); an enumerated fleet runs alphabetical NAME order
  — the gap lands on the last-pushed destination; naming IS ordering.
- `build-pr` (dev-role PR lane) stays OUT of scope: its forge push is the
  dev lane's transport, not a release destination.
- Suites: NEW t28 (containers) and t63 (charts) execute the enumerators
  against fixture pairs files (zero/one/many/disabled/bare-true/half-config
  matrix/malformed/token-leak checks); era-scanned legs re-aimed to the
  fleet script (t7 containment -> the BUILTIN_* step-env channel, t8 per-
  fleet-base trio, t11 belt laws in the script, r2 verb order, r3 fleet
  order; charts t8/t14/t15/t17/t19/t36/t45/t46/t59/t60). t45 recount:
  charts 13->15, containers 14->15, TOTAL 46->49; the two fleet scripts join
  the script-line inventory. push-argocd EVENT_SHA cite 148->177.

## Validation (PR-1)

Sweep vs baseline (PATH includes ~/.local/bin per AGENTS): ci-surface
rc1(abort@t4) -> rc0 10/10; forgejo-build-containers 54, forgejo-build-
charts 60, forgejo-main-sync 24, amd-gpu-naming 5, cf140-drift 5,
cf178-checklist-law 7, renovate forgejo-move-config 8, node --test
aislop-pin-parity 5/5 — all unchanged green. agent-board-coord trio with
CHUNK_BASE=base: agents-md rc0, rulesync-surface rc0, gate rc1 ONLY at the
pre-existing t17 SHELL13 drift (verified identical in a pristine
origin/main worktree). Pre-existing reds identical before/after:
cf178-pr-lane P9 (branch-name context), forgejo-lfs t11 (fork-base drift,
fence scope = charts/services only — the .github move is out of scope),
audio-ad-detection t25-t28 (unvendored app-template subchart).

## Validation (PR-2, mirror-push-destinations)

Full services sweep on this branch, compared with the same sweep in the
pristine main checkout: forgejo-build-containers 55 ok (54 + t28),
forgejo-build-charts 61 ok (60 + t63), forgejo-main-sync 24 ok,
forgejo-ci-surface 10 ok, forgejo-push-argocd / forgejo-push-mirrors /
forgejo-tag-state / forgejo-packages / amd-gpu-naming / actual-budget /
cf140-drift / cf178-checklist-law / renovate forgejo-move-config all green,
agent-board-coord agents-md + rulesync-surface rc0. Reds identical on
pristine main (pre-existing, not branch-caused): audit-trail /
forgejo-ssh-audit-trail / forgejo-ssh-gateway t1 (storm-runs/ at repo
root), dev-forgejo-runner t17 + dev-mcp-fleet t7 (live-state drift),
forgejo-builder-bootstrap b3/b9, forgejo-renovate t8, llama-cutover c4,
radiance-relocation p8; media-slskd-conflict / media-lidarr-betanin-mount
are dirty-tree/branch-shape artifacts by design; gpu-forgejo-runner g7 +
hivetools d4 red ONLY against the stale LOCAL main branch (33-behind
checkout), green against origin/main — environment, verified. cf178-pr-lane
P9 and the gate t17 SHELL13 drift stay exactly as recorded for PR-1.
