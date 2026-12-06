# Mirror-push fan-out — instance configuration runbook

Owner-facing schema and posture truth for the repository mirror fan-out
(cf-159 C11, D41/D42 — the argocd-sync R8 structure with the name family
swapped): which Actions keys to set, in what format, and what each
configuration state does. The scripts and workflows carry zero repo
mappings — this file is the sole home of the live destination URLs.

## 1. What this fan is

`main-sync.yaml`'s unguarded `push-mirrors` call job runs
`.forgejo/workflows/push-mirrors.yaml` (every role fires since the owner
ruling 2026-12-04 — §8). Its "resolve mirror pairs" filter
step selects the `MIRROR_PUSH_*` key family out of the delivered
vars+secrets context dumps into a 0600 pairs file, and
`scripts/mirror-push.sh` validates that file, pushes
`HEAD:refs/heads/<branch>` plain (never force) to every delivered
destination, and aggregates: red iff any leg refused. The job is
fleet-blind: adding or retiring a destination never touches the repo.

## 2. Instance config

Per destination, create the key SET **instance-side on the instance that
should ship content** (every role fires the fan since the owner
ruling 2026-12-04 — §8; an instance with no keys simply skips green):

| Name | Surface | Meaning |
| --- | --- | --- |
| `ROLE` | var | comma list, e.g. `prod` or `dev,prod`; the work and sync jobs guard on it — the mirror fan itself fires on every role since the owner ruling 2026-12-04 (§8) |
| `DEBUG` | var | `true`/unset; the family debug-dump toggle — **not consumed by push-mirrors today**, listed for family completeness |
| `MIRROR_PUSH_<NAME>_TARGET` | var | the destination repo URL, `https://` only, no `@` userinfo, no query and no whitespace (the script injects credentials after the scheme; a pasted stray space dies illegibly in curl); a trailing `/` is trimmed |
| `MIRROR_PUSH_<NAME>_TOKEN` | secret | the write PAT used with the `x-access-token` identity |
| `MIRROR_PUSH_<NAME>_BRANCH` | var (optional) | the target branch; **unset defaults to `upstream`** on a `_TARGET` leg (the D41 content-branch value); a `_BRANCH` with NO `_TARGET` makes the destination this repository itself (§8) |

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

A destination EXISTS when its `_TARGET` **or** its `_BRANCH` carries a
value; a `_TOKEN` must ride with either (owner ruling D41: "Fail red";
the BRANCH side became a destination too per the owner ruling of
2026-12-04 — §8). A non-empty `_TARGET` is the external destination with
the optional `_BRANCH` leg; a non-empty `_BRANCH` WITHOUT a `_TARGET` is
the same-repo destination. The half pairs are config **RED**: TARGET
without TOKEN, TOKEN without a TARGET or BRANCH, and BRANCH without a
TOKEN — plus the all-empty residue of a one-sided key delete.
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
| no keys / empty pairs file / missing file / TOKEN-only residue | ONE `::warning::` naming the `MIRROR_PUSH_*_TARGET` and `MIRROR_PUSH_*_BRANCH` families, exit 0 GREEN — the designed not-configured state; the missing-file half is ruled warn-green (the filter runs earlier in the same job, so a broken filter reddens the job before the fan ever sees it) |
| half pair (TARGET without TOKEN, TOKEN without a TARGET or BRANCH, BRANCH without TOKEN, all-empty residue) | the run DIES, exit 2, naming the offending **segments** — validation gates the whole fleet, healthy legs do not push while a sibling is half-configured (both directions, D41(2)) |
| BRANCH-only triple (TOKEN + BRANCH, no TARGET) | a same-repo destination (§8): pushes this repository's HEAD to BRANCH; if the runner delivers no repository context the leg names itself config RED before any push |
| malformed key segment or malformed value (non-https URL, `@`/`?` in URL, whitespace in URL or BRANCH) | RED, exit 2 — raw KEYS are named, values and url text never are |
| corrupt pairs file | RED naming the path and class (an engine surprise, never the warn lane) |
| refused non-fast-forward | `result=refused` loud per leg, ALL destinations still attempted, job RED; the target is NEVER moved by force (D15) |
| all ok | per-leg `result=ok` / `result=up-to-date` (calm green) audit lines + one summary, GREEN |

## 6. Add or remove a destination

Instance config only — add (or remove) the whole key set, zero code,
zero YAML; the fan picks the new set up on the next fire (or a
`push-mirrors.yaml` workflow_dispatch run with the `select` input to hit
one destination only). **Retiring means removing the whole set
together**: for a `_TARGET` leg deleting only `_TOKEN` (or leaving an
orphan `_BRANCH`) makes the whole fan go half-pair RED, not just that
leg; for a BRANCH-only triple (§8) the set is TOKEN + BRANCH and the
same law rides.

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

## 8. Owner ruling 2026-12-04 — role-agnostic fan and the BRANCH-only triple

Owner ruling, verbatim: "push repository mirrors is being skipped
because it's ROLE=dev. It should skip without error if there are no keys
provided. Additionally, support pushing to another branch on the same
repo by only setting the _BRANCH value — that'll allow the dev instance
to ship upstream->main."

What changed:

- **Role-agnostic fire.** The ROLE guard is gone from `push-mirrors.yaml`
  and from the `main-sync.yaml` call job (belt and hop both open). Every
  role fires the fan on every main push.
- **Skip-green without keys.** An instance with no mirror keys is the
  unconfigured fleet: the script's ONE `::warning::` line names both key
  families, exits 0, and the next fire covers it. No keys, no error —
  the warning is the visible record, never a red.
- **BRANCH-only triple.** `MIRROR_PUSH_<NAME>_BRANCH=ship-main` plus
  `MIRROR_PUSH_<NAME>_TOKEN=<write PAT>`, and NO `_TARGET` key, means:
  ship this repository's HEAD to the branch `ship-main` on THIS
  repository. The destination is derived at push time from the runner's
  own context (`GITHUB_SERVER_URL`/`GITHUB_REPOSITORY`, `FORGEJO_*`
  fallback) — no URL ever enters the repo, so fleet-blindness holds.
  This is the shape that lets the dev instance ship upstream->main.
- **No ping-pong.** `main-sync` fires on `main` only, so a BRANCH-only
  leg onto a NON-main branch cannot re-trigger the fan. A BRANCH-only
  leg with `BRANCH=main` targeting the same repository is a plain
  up-to-date no-op at worst — the calm green, not a loop.
- **Prod posture unchanged.** An instance that already carries complete
  key triples (the §3 example) behaves exactly as before: same
  destinations, same branches, same pair-integrity law (§4). The prod
  instance keeps its keys and its pushes; only the never-firing dev-role
  class died.

**Gotchas (live-observed 2026-12-05, dev fan run 123)**

- **Reversed prefix.** `PUSH_MIRROR_<NAME>_BRANCH` never matches the grammar.
  The keys are `MIRROR_PUSH_<NAME>_<ASPECT>` (`_TARGET`, `_TOKEN`, `_BRANCH`).
  A reversed name matches no aspect suffix, so the filter and the validator both
  skip it silently — it is not even reported as a malformed key, and the fan
  reads that destination as absent.
- **A stray `_TARGET` outranks a clean repo scope.** `resolve mirror pairs`
  serialises `toJSON(vars)`, and that map already carries every delivered
  scope merged: repo, org, and instance-global Actions variables. One leftover
  `MIRROR_PUSH_<NAME>_TARGET` in ANY of them reaches the validator and reddens
  the whole fan at pair integrity (§4's TARGET-without-TOKEN half pair) even
  when the repo scope looks complete. The violation line names the segment and
  withholds the value, and it never names the scope the key arrived from, so the
  hunt walks all three.
- **`_TOKEN` is never optional.** A BRANCH-only leg still needs its write PAT:
  BRANCH without a TOKEN is the same §4 half-pair RED as the external shape.
  TOKEN-only residue is the one arrangement that reads as unconfigured;
  BRANCH plus TOKEN, no TARGET, is the same-repo destination.
