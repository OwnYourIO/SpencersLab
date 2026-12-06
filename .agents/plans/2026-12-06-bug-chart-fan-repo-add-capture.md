# fix(ci): run 549's two chart cells died blind in the captured helm legs — absorb + surface

Date: 2026-12-06. Branch: `fix-run549-chart-fan-repo-add` off `origin/main`
(b0ad374c6). Standalone follow-up round on the chart lane after #159 merged
(the credit-contention fix, main `aa888a064`). Triage-of-record for the five
evidence entries + the one repo-side fix the evidence supports.

## Triage table

| UI run | internal | event | failing cells (raw row → job) | class |
|---|---|---|---|---|
| 549 | 580 | push main (`aa888a064`, the #159 merge) — the "improved" fan | row 22 → `build-charts.build (hyperion)` (task 3635) and row 24 → `build-charts.build (immich-analyze)` (task 3638). Both `exit 1` at 14:46:06.2, 31 ms apart, ~131 s into a captured helm step after a 7-min checkout | (c) NEW — transient upstream-index blackhole; NOT credit contention (never reached credit — #159's absorb legs demonstrably work: row 23 absorbed a `fetch first` refusal and landed) |
| 543 | 574 | renovate PR #74 (toolhive-operator v0.77.0) | `pr none (none)` sentinel (task 3591) | zombie-sweep retro-fail: raw log shows `🏁 Job succeeded` at 06:37:33; task row flipped to failure at 06:51:26 (~14 min = 10 m zombie timeout + 5 m cron phase). Run-524 dossier family |
| 540 | 571 | renovate PR #81 (radiance v2.6.0) | `release none (none)` sentinel (task 3572) | same zombie-sweep retro-fail shape (log-success at 06:27:47, sweep-fail at 06:41:26) |
| 538 | 569 | renovate PR #102 (hugo v0.171.1) | `pr forgejo-host-runner` (task 3562) | (b) deterministic — Renovate bumps the `# renovate: datasource=github-releases depName=gohugoio/hugo` ARG but `ARG HUGO_SHA256` is a deliberate manual-pin that cannot follow → `sha256sum -c ... FAILED` at every such PR |
| 535 | 566 | renovate PR #13 (strata v0.2.28) | `pr strata` (task 3548) | (b) deterministic — Renovate's built-in dockerfile manager bumps the `FROM ghcr.io/niko1221/strata:<flavor>` tags, but the runtime stage hardcodes the engine roots `0.1.59-linux-x86_64-hip-{halo,rx9070}`; ≠0.2.13 flavors carry a different engine package version → `COPY --from` "not found" |

538/535 root evidence (raw logs, `…/actions/runs/<ui>/jobs/<row>/attempt/1/logs`):
- 538 row 3: `sha256sum: WARNING: 1 computed checksum did NOT match` on
  `hugo_extended_0.171.1_linux-amd64.tar.gz` vs the 0.151.0 digest still pinned.
- 535 row 3: `COPY --from=engine-strix /opt/strata/components/engine/0.1.59-linux-x86_64-hip-halo`
  → `"…": not found` on `strata:0.2.28-rocm-gfx1151`.

549 root evidence: rows 22/24 both ended checkout (`git log -1` echo) at
14:43:55.9, then `⚙️ [runner]: exitcode '1'` at 14:46:06.2 — i.e. exactly the
kernel `connect()` timeout (~131 s) after the step's helm calls began. The
step(s) that run there are `Add repositories` (`scripts/forgejo-helm-repo-add.sh`)
and the smoke `helm dependency update` — BOTH captured (`> x.log 2>&1`) with no
failure leg, so the decisive helm error died with the job sandbox. A healthy
cell's repo-add took 7 m 46 s in that fan (row 23), so one upstream index host
blackholing packets for ~2 min at 14:43:55→14:46:06 kills exactly the cells
whose loop reaches that row mid-window — and today it kills them with zero
evidence. (Whether the death sat in repo-add or the smoke dep-update cannot be
told from the surviving logs — that indistinguishability IS the defect; both
legs now fail loud.)

## Ledger state (asked explicitly)

`git ls-remote origin 'refs/tags/charts/*' | wc -l` = **75**; chart dirs = **75**;
one tag per chart, zero charts without a tag, and per-chart `git rev-parse
<peel>:charts/<name>` == `origin/main:charts/<name>` for all 75 → **backlog 0,
fully converged**. Timeline: the ledger was bootstrapped 2026-12-06 by three
fans — the 06:03–06:10 fan credited ~48 charts and died like run 531 did
(pre-#159 starve), fan 549 re-covered 16 of the 18 stragglers and died on the
two above, and run 550 (the #135 merge fan) credited hyperion (`b0ad374c6`) and
immich-analyze (`8520efcd2`) at 34 s/30 s each — the recovery law working as
designed. Expected next-fan behavior: changed set empty (per-object tags cover
the tree, sentinel cell only); with this fix, a repeat of the 14:46:06 event is
either absorbed by a retry (green) or dies loudly naming the repo row and
carrying the helm error in the job log.

## The fix (chart-lane, one concern)

`scripts/forgejo-helm-repo-add.sh`: per-row `timeout ${ADD_TIMEOUT:-60}` +
`${ADD_ATTEMPTS:-3}` attempts with 2 s backoff; exhaustion `die`s naming
name/url/attempts (rc 2). `timeout` wraps the call without touching the argv,
so the t21 executed contract (`helm repo add <name> <url>`) parses unchanged.
`.forgejo/workflows/build-charts.yaml`: the four blind captured legs (3×
`Add repositories`, 1× smoke `dep-update`) gain the file's own established
failure idiom (`if ! …; printf … FAILED …; tail -n 20 <leg>.log >&2; exit 1`)
— same shape credit-heal and the publisher heal belts already carry.

NOT touched (per launch bounds): containers lane (538/535 belong to
`containers/forgejo-host-runner` / `containers/strata` + renovate config),
coder lane, instance config (540/543 need the run-524 dossier's owner legs:
`ZOMBIE_TASK_TIMEOUT=5m` + `cron.stop_zombie_tasks @every 1m`, and the
external watchdog — repo-side there is nothing safe to change).

## Commands (executed battery, t57-style — all run on this branch)

- `bash -n scripts/forgejo-helm-repo-add.sh` → OK
- `python3 -c "import yaml; yaml.safe_load(open('.forgejo/workflows/build-charts.yaml'))"` → OK
- green: real script over the live tree, fresh `HELM_PLATE` → rc 0, 81 lines
- transient absorbed: stub helm failing attempt 1 → rc 0, 2 argv attempts
- exhaustion loud: stub helm always-failing, `ADD_TIMEOUT=1 ADD_ATTEMPTS=3` →
  rc 2, `forgejo-helm-repo-add: helm repo add loki https://… failed after 3
  attempts of 1s`, counter=3
- `bash tests/services/forgejo-build-charts.sh` → **PASS (55 ok)** incl. t21
  (script contract executed over stub helm), t42 (capture legs executed:
  quiet-default + DEBUG arm + unguarded mutant), t57 (forced-contention retry path)
- `bash tests/services/forgejo-main-sync.sh` → PASS (24 ok)
- `bash tests/services/forgejo-push-argocd.sh` → PASS (9 ok)
- `bash tests/services/forgejo-ci-surface.sh` → FAIL t4 **pre-existing on
  main** (stale `docker-build.yaml` claims in `skills/seaweedfs-debug/
  references/mcp-server-spec.md:281,287` — byte-identical red on the stashed
  baseline; separate concern, reported, not mixed into this branch)
- `npx aislop ci --changes` → 0 errors / 0 warnings (164 files)
- no chart dirs touched → helm lint/package N/A by the letter of the rule;
  the lane's own contract suites above are its validation
