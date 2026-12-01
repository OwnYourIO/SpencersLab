# Mirror-push fan-out — instance configuration runbook

Owner-facing schema and posture truth for the repository mirror fan-out
(cf-159 C11, D41/D42 — the argocd-sync R8 structure with the name family
swapped): which Actions keys to set, in what format, and what each
configuration state does. The scripts and workflows carry zero repo
mappings — this file is the sole home of the live destination URLs.

## 1. What this fan is

`main-sync.yaml`'s prod-only `push-mirrors` call job runs
`.forgejo/workflows/push-mirrors.yaml`. Its "resolve mirror pairs" filter
step selects the `MIRROR_PUSH_*` key family out of the delivered
vars+secrets context dumps into a 0600 pairs file, and
`scripts/mirror-push.sh` validates that file, pushes
`HEAD:refs/heads/<branch>` plain (never force) to every delivered
destination, and aggregates: red iff any leg refused. The job is
fleet-blind: adding or retiring a destination never touches the repo.

## 2. Instance config

Per destination, create the key SET **instance-side on the prod
instance** (the only writer, D14):

| Name | Surface | Meaning |
| --- | --- | --- |
| `ROLE` | var | comma list, e.g. `prod` or `dev,prod`; the fan jobs guard on `contains(vars.ROLE, 'prod')` — only prod pushes out |
| `DEBUG` | var | `true`/unset; the family debug-dump toggle — **not consumed by push-mirrors today**, listed for family completeness |
| `MIRROR_PUSH_<NAME>_TARGET` | var | the destination repo URL, `https://` only, no `@` userinfo, no query and no whitespace (the script injects credentials after the scheme; a pasted stray space dies illegibly in curl); a trailing `/` is trimmed |
| `MIRROR_PUSH_<NAME>_TOKEN` | secret | the write PAT used with the `x-access-token` identity |
| `MIRROR_PUSH_<NAME>_BRANCH` | var (optional) | the target branch; **unset defaults to `upstream`** (the D14 content-branch value) |

`<NAME>` is an UPPER_SNAKE segment (`PROXY_BACKUP`, `DEV`, `PROD` — any
name works); the destination's display name is the lowercased, hyphenated
form (`PROXY_BACKUP` → `proxy-backup`, and that is what audit lines and
the `select` list use). Scope wording is deliberately agnostic until the
owner rules (D36/OQ-C11-b): never create a same-named twin at the other
scope — a twin resolves first and shadows the intended value silently.
The ArgoCD pair keys ride the org Actions scope by the 2026-11-23 owner
ruling; cited as comparison only, not a ruling for these keys.
Collision law: the filter merges the vars dump first and the secrets dump
last, so a secret named identically to a var wins.

## 3. Worked example (the current live destinations)

As key sets:

```
MIRROR_PUSH_DEV_TARGET         (var)    https://git.scifi.farm/CuratedForest/SpencersLab.git
MIRROR_PUSH_DEV_TOKEN          (secret) <dev write PAT>
MIRROR_PUSH_PROXY_BACKUP_TARGET (var)   https://git.scifi.farm/CuratedForest/Proxy-Backup.git
MIRROR_PUSH_PROXY_BACKUP_TOKEN (secret) <proxy-backup write PAT>
MIRROR_PUSH_GITHUB_TARGET      (var)    https://github.com/OwnYourIO/SpencersLab.git
MIRROR_PUSH_GITHUB_TOKEN       (secret) <write PAT — same value as the standing PUSH_TOKEN_GH>
MIRROR_PUSH_GITHUB_BRANCH      (var)    main
```

The DEV and PROXY_BACKUP `_BRANCH` keys stay unset, so both push
`HEAD:refs/heads/upstream`. The GitHub twin (D43 — the direct push moved
into this fan) is the ONE destination that overrides that default:
`MIRROR_PUSH_GITHUB_BRANCH=main` is REQUIRED. A github triple WITHOUT
`_BRANCH` is valid config the validator deliberately does not reject
(D41's default law), and it pushes a new `upstream` BRANCH onto the
twin — a silent surprise, not a red. Mint checklist line (OQ-C12-a):
all three keys, main included. A `MIRROR_PUSH_PROD_TARGET`-shaped name
is equally valid — the segment is arbitrary, which is exactly what makes
the fan fleet-blind.

## 4. Key-triple law

A destination EXISTS when its `_TARGET` carries a value. Its `_TOKEN`
must exist with it: a TARGET without a TOKEN is config **RED** (owner
ruling D41: "Fail red"), and so are the other half pairs — an orphan
TOKEN row or an orphan BRANCH row in a fleet that has any TARGET.
Create each pair together; `BRANCH` is the only optional side — with the
one REQUIRED-by-effect exception: the GitHub twin's
`MIRROR_PUSH_GITHUB_BRANCH=main` (§3; OQ-C12-a — a branchless github
triple is valid config and silently lands a new `upstream` branch on the
twin, the edge the validator intentionally does not extend to). This
re-keys the old join-key premise: there is no name-match step left, the
aspect suffix IS the link.

## 5. Postures (what each configuration state does)

| State | Behavior |
| --- | --- |
| no keys / empty pairs file / missing file | ONE `::warning::` naming the `MIRROR_PUSH_*_TARGET` family, exit 0 GREEN — the designed not-configured state; the missing-file half is ruled warn-green (the filter runs earlier in the same job, so a broken filter reddens the job before the fan ever sees it) |
| half pair (TARGET without TOKEN, TOKEN-only, BRANCH-only, all-empty residue) | the run DIES, exit 2, naming the offending **segments** — validation gates the whole fleet, healthy legs do not push while a sibling is half-configured (both directions, D41(2)) |
| malformed key segment or malformed value (non-https URL, `@`/`?` in URL, whitespace in URL or BRANCH) | RED, exit 2 — raw KEYS are named, values and url text never are |
| corrupt pairs file | RED naming the path and class (an engine surprise, never the warn lane) |
| refused non-fast-forward | `result=refused` loud per leg, ALL destinations still attempted, job RED; the target is NEVER moved by force (D15) |
| all ok | per-leg `result=ok` / `result=up-to-date` (calm green) audit lines + one summary, GREEN |

## 6. Add or remove a destination

Instance config only — add (or remove) the whole key set, zero code,
zero YAML; the fan picks the new set up on the next fire (or a
`push-mirrors.yaml` workflow_dispatch run with the `select` input to hit
one destination only). **Retiring means removing BOTH sides together**:
deleting only `_TOKEN` (or leaving an orphan `_BRANCH`) makes the whole
fan go half-pair RED, not just that leg.

## 7. Owner mint inventory and sequencing

- **Create the key sets from §3 BEFORE re-merging** (OQ-C11-a/OQ-C12-a,
  one window): the dev pair, the proxy-backup pair once its PAT exists,
  and the D43 github triple **with `MIRROR_PUSH_GITHUB_BRANCH=main`**.
  Between the merge and the keys existing the fan warn-greens with the
  one no-mirror-destinations warning and the mirrors lag — visible, by
  design, never red; creating the keys first closes that window entirely.
- The proxy-backup write PAT is the **still-pending D16 mint**. Until it
  is minted, create NO `MIRROR_PUSH_PROXY_BACKUP_*` keys at all — the
  half-pair posture above reddens the fan, so a TARGET-only leg is worse
  than no leg; the dev mirror pushes green on its own complete pair.
- **DO NOT DELETE the standing `PUSH_URL_GH`/`PUSH_TOKEN_GH` pair**
  (D44(6)): what D43 retired is main-sync's *use* of them — `build-charts`
  (the GitHub Releases publish) and `build-containers` still consume both
  keys, and deleting them would break those lanes. The github `_TOKEN`
  may carry the same PAT value.
- Hygiene: the old pre-C11 mirror config — the C10 record blobs and the
  dev/proxy-backup `PUSH_URL_*`/`PUSH_TOKEN_*` placements — has no
  readers once the key sets land, deletable at the owner's convenience;
  the GH pair of the bullet above is the named exception.
- Dropped-gate truth (D43/D44(4)): the sync fan-out no longer waits for
  the GitHub push — the D59 ordering gate was retired by owner ruling
  ("Drop the gate entirely") and only the builder wait remains. The
  stale window is one fan and self-heals: every next push re-syncs, and
  both the mirror and argocd fans keep their standalone dispatch hatches
  to replay either side by hand. A red mirror leg shows in the very run
  whose syncs raced it — visibility substitutes for the dropped gate.
