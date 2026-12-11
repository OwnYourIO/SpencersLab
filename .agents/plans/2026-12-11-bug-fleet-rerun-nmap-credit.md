# 2026-12-11-bug-fleet-rerun-nmap-credit — build-release cells LOUD-die on rerun after their own mint

## Symptom

Post-#241 prod fan (UI run 1019 = internal run 1055, push `135b5b28a` = #101
k3s merge, sha also carrying #241 `7c40dc1da` in its back). The
`release containers (forgejo-host-runner)` cell (row 18) died in the belt step
with

```
container-push-fleet: build-release: no nmap entry for forgejo-host-runner — the ledger N is unresolved and dies LOUD at the cell, never N=1
```

exit 2. Attempts 2 and 3 failed byte-identically; the lane is RED and no
rerun of that run can ever pass.

## Diagnosis (evidence, not the launch hypothesis)

The first-fire hypothesis was DISPROVEN: `forgejo-host-runner` is not a
zero-tag directory — `git ls-remote` answers
`containers/forgejo-host-runner/2026.12.1…2026.12.4` (`.1/.2/.3` from earlier
fans; `.4` peels at `135b5b28a`, THIS run's event sha), and every one of the
15 `containers/` dirs now has ledger tags. The D69 first-fire paths are also
intact in code (`forgejo-tag-state.sh changed` first-fire include, executed at
suite legs t26/t27; the ledger-step seed `STAMP.1` for an empty lineage,
executed at t21-A).

Raw-log route (playbook `.agents/notes/2026-12-08-run597-…`):

- attempt 1 row 18 (16:47): `changed=["coder-workspace","forgejo-host-runner","music-assistant","strata"]`;
  the cell built, pushed `forgejo-host-runner:26.12.4 + latest + main`
  (`container-fleet: dest=forge result=ok`), and minted
  `containers/forgejo-host-runner/2026.12.4` at `135b5b28a` — green.
- attempt 3 row 7 `detect containers` (18:16):
  `changed containers: ["coder-workspace","music-assistant","strata"]`,
  `nmap={"coder-workspace":"2026.12.7","music-assistant":"2026.12.2","strata":"2026.12.4"}` —
  forgejo-host-runner legitimately GONE (its derived base now peels at HEAD,
  so its path diff is empty — the ledger working exactly as designed).
- attempts 2/3 row 18: the same cell re-ran anyway — the matrix rows freeze
  at the run's first attempt while detect re-resolves `changed`/`nmap` per
  attempt. The stale cell consumed the fresh 3-entry nmap and the
  never-guess-N=1 guard fired exactly as written.

Root cause: the enumeration fleet never disagrees with itself WITHIN an
attempt (nmap keys == changed keys == matrix keys); the skew is ACROSS
attempts of a rerun. Any cell that succeeds and mints credit, in a run that
later goes red and is rerun, LOUD-dies forever after. The launch brief's
second hypothesis (two enumeration passes disagreeing) is the confirmed class.

## Fix — the rerun-credit law

A cell whose name is not in the FRESH changed set already earned this run's
ledger credit; it no-ops green with an announce instead of dying:

- `scripts/container-push-fleet.sh` belt: before the die, membership check on
  the new `CHANGED_JSON` env — outside the set: announce + write `{}` free-N
  + exit 0; inside the set (or `CHANGED_JSON` empty = membership unconfirmed):
  the die-LOUD line is byte-unchanged and stays.
- `.forgejo/workflows/build-containers.yaml`: belt step gains the
  `CHANGED_JSON` wiring; build+push and mint steps get the same membership
  gate (the mint gate must precede the `publish.env` source — the stale cell's
  build never wrote it); header documents the law in the Runs paragraph.

The guard's original purpose is untouched: a name still IN the fresh set with
no entry (unreadable or ahead-of-clock ledger) still dies LOUD naming the cell.

## Battery

New executed leg t29 (five scenarios over the shipped chain on the t22 stub
shims): stale cell green at belt/build/mint with zero registry traffic and an
empty free-N map; in-set missing entry still LOUD; empty (unconfirmed) set
never buys the no-op; D69 first-fire entry cell-side (free N=1, six-tag mirror
at calendar `.1`, plain build). Static half pins the wiring + `never N=1`
survival.

## Commands

```
bash tests/services/forgejo-build-containers.sh   # 56 ok (55 baseline + t29)
bash tests/services/forgejo-main-sync.sh          # 25 ok
bash tests/services/forgejo-push-argocd.sh        # 9 ok
bash tests/services/forgejo-ci-surface.sh         # 10 ok
bash tests/services/forgejo-build-charts.sh       # 61 ok
bash tests/services/forgejo-push-mirrors.sh       # 22 ok
npx aislop scan --changes --json                  # score 100, 0 findings
npx aislop ci --changes                           # 0 errors 0 warnings
```

Baseline: 55 ok measured on pristine `origin/main` (`809d3c54e`, post-#241 +
#100/#101 + charts/base bumps through 2026.12.9) before any edit; the branch
is exactly that sha + this change. No chart touched (no lint/template leg
applicable).

## Handoff

Branch `fix-1019-fleet-nmap-credit` off `origin/main`, pushed per the launch
brief; PR via the Forgejo API. Landing is owner-owned. After merge the
current lane RED self-heals: the next fan either re-covers or (if the lag was
all minted) answers the sentinel; run 1019 itself becomes rerunnable — its
forgejo-host-runner row no-ops green on the fixed shape only at the NEW code
on main, so the immediate recovery is simply the next fan.
