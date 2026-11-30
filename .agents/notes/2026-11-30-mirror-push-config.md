# Mirror-push fan-out — instance configuration runbook

Owner-facing format and posture truth for the repository mirror fan-out
(cf-159 C10, D39): what vars and secrets need to be set, in what format,
and what each configuration state does. The scripts/workflows carry zero
repo mappings — this file is the sole home of the live destination URLs.

## 1. What this fan is

`main-sync.yaml`'s prod-only `push-mirrors` call job runs
`.forgejo/workflows/push-mirrors.yaml`, which maps the two instance-config
surfaces below into env and calls `scripts/mirror-push.sh`. The script
parses the destination records, joins them by name to the token records,
pushes `HEAD:refs/heads/<branch>` plain (never force) to every configured
destination, and aggregates: red iff any leg refused.

## 2. Instance config

Create both keys **instance-side on the prod instance** (the only writer,
D14). Scope wording is deliberately agnostic until the owner rules
repo-vs-org (D36): never create a same-named twin at the other scope — a
twin resolves first and shadows the intended value silently (the
push-argocd no-repo-twin lesson, ported to vars as a caution, not as a
scope claim for these keys).

| Name | Surface | Format |
| --- | --- | --- |
| `ROLE` | var | comma list, e.g. `prod` or `dev,prod`; the fan jobs guard on `contains(vars.ROLE, 'prod')` — only prod pushes out |
| `DEBUG` | var | `true`/unset; the family debug-dump toggle — **not consumed by push-mirrors today**, listed for family completeness |
| `MIRROR_PUSH_TARGETS` | var | destination records: `name|branch|url`, separated by commas or newlines, no spaces around the pipes; name matches `[a-z0-9-]+` (the join key), url https-only (ssh stays off the fan), branch usually `upstream` (the D14 content-branch value) |
| `MIRROR_PUSH_TOKENS` | secret | credential records: `name:token`, separated by commas or whitespace — one record per line is the recommended mint shape (it keeps Forgejo's per-line masking working) |

## 3. Worked example (the current live destinations)

Set `MIRROR_PUSH_TARGETS` to exactly:

```
dev|upstream|https://git.scifi.farm/CuratedForest/SpencersLab.git,
proxy-backup|upstream|https://git.scifi.farm/CuratedForest/Proxy-Backup.git
```

and `MIRROR_PUSH_TOKENS` to two `name:token` lines using the same names
(`dev:<PAT>`, `proxy-backup:<write-PAT>`).

## 4. Join-key law

The `name` in a `MIRROR_PUSH_TARGETS` record and the `name` in a
`MIRROR_PUSH_TOKENS` record must match **exactly** — it is the only link
between a destination and its credential. A new destination therefore
needs BOTH surfaces updated: one TARGETS record + one TOKENS record. The
old premise (a checked-in roster row already carrying the name) is dead
(D39, D40(12)).

## 5. Postures (what each configuration state does)

| State | Behavior |
| --- | --- |
| TARGETS unset/empty/blank-only | ONE `::warning::` (no mirror destinations configured), exit 0 GREEN — the designed not-configured state; the vault is not even read |
| target without a token record | `dest=<name> result=not-configured` warn-green per row (the pending-mint window, D35(6)) — legs with tokens still push |
| token without a target | announced, ignored, GREEN (incremental-mint softness, D35(4)) |
| duplicate target name | announced soft, FIRST record wins as the push target (D40(4)) |
| malformed record (field count ≠ 3, bad name, non-https url) | the run DIES, exit 2, naming the 1-based **record index** — fix the config; a silently-skipped row would be mirror loss (D39(c)); url text is never echoed |
| refused non-fast-forward | `result=refused` loud per leg, ALL destinations still attempted, job RED; the target is NEVER moved by force (D15) |
| all ok | per-leg `result=ok` / `result=up-to-date` (calm green) audit lines + one summary, GREEN |

## 6. Add or remove a destination

Edit instance config only: add (or delete) one `name|branch|url` record
in `MIRROR_PUSH_TARGETS` and the matching `name:token` record in
`MIRROR_PUSH_TOKENS`. Zero code, zero YAML — the fan picks the new set up
on the next fire (or a `push-mirrors.yaml` workflow_dispatch run with the
`select` input to hit one destination only).

## 7. Owner mint inventory and sequencing

- **Create `MIRROR_PUSH_TARGETS` from the worked example BEFORE re-merging
  the C10 change.** Between the merge and the var existing, every fan
  warn-greens with the one no-mirror-destinations warning and the mirrors
  lag — visible, by design, never red (D40(12)); creating the var first
  closes that window entirely.
- `MIRROR_PUSH_TOKENS` records: `dev:` re-keyed from the standing dev
  write PAT; `proxy-backup:` is the still-pending D16 mint — until it
  lands, that one row warn-skips `not-configured` green.
- Hygiene: the old per-destination `PUSH_URL_*` / `PUSH_TOKEN_*`
  placements remain deletable once the first green fire on the new
  surfaces confirms the join.
