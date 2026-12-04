# Run 454 — evidence for the runner-stall investigation

Run 454 is the first fan under the cf-159 tag-ledger system: `main-sync` on merge
`4fdf1a8656` (PR #137), 2026-12-04 ~20:56Z. Every number below is a Forgejo UI step
time, a lane-complete/ledger read, or the settled per-job status once the run
closed; nothing here is inferred.

## build-charts: teardown stall, not build failure

- Job `changes` step times: Set up job 2s, Checkout 9s, Detect changed charts 2s
  (all green), **Complete job 15m1s** -> job Failure. The lane's real work took
  ~11s; the runner's post-step hung ~15 minutes and then killed the job.
- `test-build` / `bump` / `publish-tag` were skipped (incomplete matrix) -> zero
  `charts/<name>/<Y.M.N>` tags, and the per-object ledger stayed untouched: nothing
  was credited, so the next fan re-covers it — the designed belt.
- Forgejo raw-log quirk: `/jobs/8/attempt/1/logs` served a DIFFERENT dispatch's 11s
  success log (task 1863, `build-charts.changes`, 20:56:14 -> 20:56:25). For this
  run the UI step list is the authoritative record.
- Same family as run 453 (2026-12-03/04), where matrix cells died >10 min at
  `Set up job`: runner container startup/teardown, not build logic. A first-fire
  fan multiplies the exposure by opening a full matrix at once.

## The 30-minute cancellations are a different class

- Six containers cells ended `CANCELED` at exactly 30m0s: audio-ad-detection,
  coder-workspace, forgejo-host-runner, forgejo-runner, renovate-mcp and strata
  (`release strata` settled Canceled once the run closed). That is the workflow's
  own `timeout-minutes: 30` for `build-release`, NOT the runner stall family.
  `brother-ptouch-automation` came in green at 25m14s, just inside the cap.
- No corruption: a cell cancelled before its mint step earns no ledger credit, so
  the cap acted as a real guard and the next fan re-covers those directories. This
  branch raises `build-release` to 60 minutes and leaves `build-pr` at 30 (the PR
  lane is byte-frozen by owner ruling).
- The teardown stall above is the other fault shape: the work succeeded and the
  runner never came back from its post-step.

## Run 454 final ledger state

- Containers lane (task 1865 `lane-complete`): changed set = all 15 directories —
  correct, an empty ledger puts every object on the full-tree fallback.
- 5 green and credited at `4fdf1a8656`, each as `containers/<name>/2026.12.1`:
  okd-enketo, traefik-mqtt-allowlist, vllm-radiance-mxfp4,
  brother-ptouch-automation, wekan-mcp.
- 4 red: snapcast (`useradd` exit 9), gpt-researcher (numpy source build on a
  compiler-less base) and gpt-researcher-frontend (framer-motion/csstype
  typecheck) — all root-caused and fixed on this branch — plus music-assistant, a
  transient `deb.debian.org` apt flake with no repo change.
- 6 cancelled at the cap: audio-ad-detection, coder-workspace, forgejo-host-runner,
  forgejo-runner, renovate-mcp, strata.
- Tally: 5 green + 4 red + 6 cap-canceled = 15.
- Charts lane: 0 tags (the `changes` teardown stall). Coder lane: 0 templates
  landed (client/server version mismatch).
