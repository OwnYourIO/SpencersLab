# 2026-12-10 refactor: fleet-enumeration-only (owner ruling 2026-12-10)

## Goal

Remove the built-in destination-fleet mode from both push lanes
(`build-containers.yaml` + `build-charts.yaml` and their fleet scripts),
keeping ONLY the dynamic `PUSH_CONTAINER_<NAME>_*` / `PUSH_CHART_<NAME>_*`
enumeration (owner ruling 2026-12-10: "I don't need the support for 2
modes"). The owner's fleet is FORGE-ONLY for both lanes going forward.

Trigger: run 803 died exit-2 `the built-in fleet needs the PUSH_TOKEN_GH
channel` — the builtin synthesis demanded a channel the owner had
intentionally deleted (`PUSH_TOKEN_GH` + `PUSH_URL_GH` are gone; their
secrets must never be re-read by any lane code).

## Changes

- `scripts/container-push-fleet.sh`: resolve() zero-names => LOUD RED
  (`no destinations configured — define PUSH_CONTAINER_<NAME>__* vars`),
  never a built-in synthesis; BUILTIN_GH_TOKEN/BUILTIN_FG_TOKEN channels
  deleted; token_for reads the pairs file only; fleet entries drop `cred`.
  AUTH(basic)/USER(login) defaults machinery stays for enumerated legs.
  Header: fleet-law paragraph + NAME-vs-aspect grammar note (a NAME equal
  to an aspect word parses but stutters — legal, poor style).
- `scripts/chart-push-fleet.sh`: same shape — zero-names RED, the
  github/registry builtin pair and its PUSH_URL/CR_TOKEN/FORGE_PKG_TOKEN
  channels deleted; every token reads `PUSH_CHART_<NAME>_TOKEN` from the
  pairs file at call time. Zero-ENABLED (delivered all-disabled) stays
  resolve-green (the Derive step owns that RED, unchanged law).
- `.forgejo/workflows/build-containers.yaml`: headers re-truthed (Tags,
  Calendar-N gap law, Credentials, Push-destinations fleet law with the
  bootstrap retirement cite); belt step drops the BUILTIN_* env bindings;
  the release job now binds ZERO credential env keys (pairs file only).
  build-pr untouched (inline FORGE_PUSH_TOKEN login, single destination).
- `.forgejo/workflows/build-charts.yaml`: fleet-law + credential-topology
  paragraphs re-truthed (2026-12-06 D22-supersession lineage kept; the
  containment is now total — no destination PAT in any step env); prep /
  package / registry steps drop CR_TOKEN, PUSH_URL and FORGE_PKG_TOKEN
  bindings; NAME-vs-field grammar note at the filter step.
- `.forgejo/workflows/push-argocd.yaml`: cite-only 177 => 182 re-cite of
  the build-charts EVENT_SHA anchor (the moved-cite duty main-sync t18
  enforces for any line-shifting commit).
- Suites: `forgejo-build-containers.sh` (t7 zero-credential-release-job +
  PUSH_TOKEN_GH zero file-wide + FORGE_PUSH_TOKEN once (PR lane); t8
  base-blind script flip; t11 defaults pins replace built-in auth shapes;
  r3 zero-names-RED pin replaces the ghcr-first pin; t28 battery swaps
  the builtin cases for zero-names RED + forge-only green; the executed
  t22 chain rides a fixture-enumerated acme+forge fleet).
  `forgejo-build-charts.sh` (t8 credential-topology flips to zero
  bindings + pairs-file surface; t9 fleet-data identity flip; t17
  publish-<name> remote; t35/t43/t46/t59/t60 stage fixture fleets; t58
  clobber-guard swaps to the pairs filter; t63 battery swaps the builtin
  case for zero-names RED + forge-only green).
  `forgejo-ci-surface.sh` (t5: PUSH_TOKEN_GH/PUSH_URL_GH join the dead
  rosters, PUSH_CONTAINER_ joins the skill must-have; t7 chart-clause
  tuple follows the re-worded AGENTS law).
  `forgejo-main-sync.sh` (t5 rationale comments re-truthed — the pins and
  counts are unchanged, main-sync never read the pair).
- Docs: `.rulesync/rules/overview.md` + regenerated `AGENTS.md` (the two
  hard-rule publish sentences now name the enumerated fleets and the
  2026-12-10 ruling); `skills/container-creation/SKILL.md` + two
  `helm-chart-creation` sentences re-aimed at the enumeration-only law.

## Verified facts

- PROD repo variables created via the Forgejo API (name-scoped
  POST /api/v1/repos/{o}/{r}/actions/variables/{NAME}, value in body; GET
  proof): PUSH_CONTAINER_FORGE_REGISTRY=forge,
  PUSH_CONTAINER_FORGE_USER=forge-push, PUSH_CHART_FORGE_TYPE=helm,
  PUSH_CHART_FORGE_REGISTRY=forge. The addendum naming (charts NAME
  FORGE, not the REGISTRY stutter) applied from the first create — the
  stutter names were never created (GET roster confirms).
- DEV instance needs NOTHING fleet-side: every release/belt/push/resolve
  step of build-containers is guarded `... && (vars.ROLE == null ||
  contains(vars.ROLE, 'prod')) && ... != '["none"]'` and the dev-role
  detect collapse answers `["none"]` anyway; build-charts' fleet steps
  all live in the publish job, job-guarded `contains(vars.ROLE, 'prod')`
  and needs-skipped behind the prod-only build job. The fleet scripts
  never execute on a dev-role instance.
- push-mirrors consumes MIRROR_PUSH_* only (zero hits in
  `scripts/mirror-push.sh` + `push-mirrors.yaml`); its p-suite still
  enforces the dated DO-NOT-DELETE note (append-only history, left
  alone, reported).

## Owner sequence

1. Vars: done by this run (list above, GET-verified).
2. Create secrets PUSH_CONTAINER_FORGE_TOKEN + PUSH_CHART_FORGE_TOKEN
   (same value FORGE_PUSH_TOKEN carries) — TIGHTLY: the merged #220 code
   flips mode when any name is defined, and until both secrets exist
   resolve sees FORGE half-configured => the next main fan is RED by
   design.
3. The next main fan runs the enumerated forge fleet immediately.
4. Merge this PR to retire builtin permanently.
5. Leftover deletables: PUSH_URL_GH / PUSH_TOKEN_GH (already deleted).

## Validation

- `bash tests/services/forgejo-build-containers.sh` — 55 ok
- `bash tests/services/forgejo-build-charts.sh` — 61 ok
- `bash tests/services/forgejo-main-sync.sh` — 24 ok
- `bash tests/services/forgejo-ci-surface.sh` — 10 ok
- Full `tests/services` sweep vs the current-main (1ac5ed6b1) baseline —
  identical roster, no new failures (pre-existing reds unchanged)
- `npx aislop ci --changes` — 0 errors / 0 warnings (165 files)
- `rulesync generate --check` clean; pyyaml parses all touched YAML;
  `bash -n` clean on both scripts; both resolve paths executed manually
  (zero-names RED, forge-only green, half-config aggregate RED,
  all-disabled RED, charts zero-enabled resolve-green)
