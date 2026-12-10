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

## PR-2 — dynamic-push-destinations (design, lands as its own branch)

Per-destination disable switches for the two publish lanes, mirror-push
enumeration law as the model but WITHOUT full pair-driven dynamism: the
destination sets stay the known fixed pairs (each destination's credential
is a fixed per-lane secret; only ENABLE/DISABLE becomes env-driven — full
mirror-style dynamism would mean secret-name derivation and buys nothing
for 2-3 destinations, stated tradeoff).

- Grammar: repo-scoped Actions VARIABLES `PUSH_GHCR_DISABLED`,
  `PUSH_FORGE_DISABLED`, `PUSH_GITHUB_DISABLED`; bare `true` disables,
  anything else (including unset) = enabled. Unknown words do not disable.
- build-containers `build-release`: a disabled destination skips its login,
  its collision-belt walk, and its pushes; the union-max N and the
  ledger-mint law re-read as SUCCESS-set = ENABLED destinations; the mint
  still rides green pushes of everything enabled. ZERO enabled destinations:
  the cell goes RED before any build (a build nobody received must earn no
  ledger credit — the recovery law). `ghcr first` order stays, scoped to the
  enabled set; with ghcr disabled the forge leg is the whole push set and
  the half-failure gap moves to ghcr's side (documented).
- build-charts publisher: same three-way (GitHub Releases+index leg vs
  instance-registry leg); zero enabled -> publisher RED loudly (a chart
  credited by its cells but published nowhere must re-cover — never a
  silent skip).
- `build-pr` (dev-role PR lane) is OUT of scope: its forge push is the
  dev lane's transport, not a release destination (documented).
- No vars set = byte-identical behavior, pinned by executed stub-env legs
  (push-matrix assertions for ghcr-disabled / forge-disabled / both /
  neither) in the two suites.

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
