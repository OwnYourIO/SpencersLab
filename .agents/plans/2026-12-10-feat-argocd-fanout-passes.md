# 2026-12-10-feat-argocd-fanout-passes — interim 3-pass fan-out per fire

## Goal (owner interim ruling 2026-12-10, argocd-fanout lane)

Application generation ORDERING means a single fan-out pass can leave some
applications' children ungenerated; the real fix (sync-wave/depends-on
ordering) rides a separate board card. INTERIM: every fan fire runs the whole
target pass N times (default 3) so operators get a converged fleet per fire.
Stacked on #223 (verdict RED + DISABLED) — the "final verdict" and
"disabled stays green" semantics the ruling names are #223's law.

## Changes

- `scripts/argocd-fanout.py`
  - `fan_out(..., passes=...)`: per-round loop — each round re-drives the
    WHOLE fleet (attempt-ALL, per-target pass-marked audit lines
    `target=<name> pass=<N> result=...`), bracketed by
    `fan-out pass=<N>/<P> begin/end ...` lines. Verdict + summary computed
    from the LAST round only. NO early exit (deterministic, idle syncs are
    seconds; a "needs retry?" heuristic would re-open the blind spot).
  - `main`: `--passes` flag (default 3, `<1` → argparse exit 2). `--dry-run`
    forced to one round (report mode: zero POSTs, no convergence semantics).
  - Summary extended: `fan-out summary: targets=… ok=… skipped=… failed=…
    disabled=… passes=… verdict=…` (counts = final round).
  - Config RED fails fast: discovery precedes the rounds (a broken pair never
    retries, zero sockets, one aggregated line).
- `.forgejo/workflows/push-argocd.yaml`: both select arms invoke `--passes 3`
  explicitly. **Retirement: when the ordering fix lands, change both arms to
  `--passes 1` (or drop the flag) — no code change needed.**
- `tests/argocd-fanout/behavior.sh`: t17 (pass counts ×3, converge-to-GREEN,
  fail-all-3 RED, disabled stable per round, `--passes 1/2`, config fail-fast,
  extended-summary order); AUDIT_RE/summary_full gain pass=/passes=;
  count-pinned core legs (t5, t10-prune, t11, t12, t14) ride `--passes 1`;
  t9/t10-sums/t16 stay on default 3 (multi-round stability proof); t14 CLI
  surface = five flags + `--passes <1` rejection arms; t15 byte-lock CORE
  baseline bumped the sanctioned way (subject-resolved to this landing
  commit — fan_out moved INTENTIONALLY; INPUT baseline stays at the verdict
  commit, nothing input-layer moved).
- `tests/notes/argocd-fanout-runbook.sh` + `.agents/notes/2026-11-17-argocd-sync-fanout.md`:
  invocation pin, flag-surface pin (five), audit/roll-up quotes, and the two
  stale green-exit claims (left over from the verdict ruling) made true.

## Commands

- `bash tests/argocd-fanout/behavior.sh` — expect 17 ok (baseline 16)
- `bash tests/argocd-fanout/disposal.sh` — expect 7 ok (unchanged)
- `bash tests/services/forgejo-push-argocd.sh` — expect 9 ok (unchanged)
- `bash tests/notes/argocd-fanout-runbook.sh` — expect 7 ok (unchanged)
- `npx aislop ci --changes` — no error-severity findings

## Out of scope (owner-owned)

- The real ordering fix (sync-wave/depends-on) — separate card.
- #223 merge order: this PR carries the verdict commit as a cherry-picked
  ancestor; after #223 squash-merges, this branch's diff vs main reduces to
  the passes change.
