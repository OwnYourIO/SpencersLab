# Tag-bootstrap runbook — one-time seed of the per-object tag ledger (cf-159 C24)

Owner-run procedure for `scripts/cf159-tag-bootstrap.sh` (D71): mints the seed
tags `charts/<name>/<ver>` and `containers/<name>/<20yy.M.N>` so the tag-era
lanes' derived-latest starts correct the moment it switches on. Seeds peel at
the LIVE `refs/heads/ci/last-built` sha — the marker is the fan-complete
invariant (D71), so every derived tag set the bootstrap produces equals
today's marker-derived set: no rebuild storm, no missed build.

Run it **once per instance** (D73: tags are per-instance refs like the marker
was). Today that means the **prod instance**; the dev instance's bootstrap runs
only **after C28** (D74: marker deletion + dev-instance bootstrap wait on C28
and >=2 green fans). The marker keeps advancing through C25-C27 and stays
authoritative until C28 — the bootstrap READS it and never writes it, and
every seed peels AT it.

Fallback honoured: an object the bootstrap misses still works — the lanes
announce an empty ledger and first-fire covers that object (bounded). The
bootstrap is an optimisation, never a cliff.

## Prerequisites

- A workspace clone of the instance repo at a quiet tip, `origin` = that
  instance. The script runs at the clone root and pushes seeds to `origin`
  with the owner's own identity.
- Env (the script holds zero route truth — both hosts arrive by env, AC4):
  - `FORGE_SERVER_URL` — the forge instance scheme+host (helm index + forge
    registry paths are composed from it).
  - `GHCR_SERVER_URL` — the ghcr scheme+host (token exchange + tags/list).
  - `FORGE_PUSH_TOKEN` — forge registry read credential (the same non-admin
    PAT the workflows use; it reads `tags/list`). Containers half only.
  - `GHCR_TOKEN` — ghcr read PAT, docker-login class. Containers half only.
- Optional `TAG_STATE_SCRIPT` to retarget the C23 helper; default is the
  `forgejo-tag-state.sh` next to the bootstrap. All minting is delegated to
  it — the bootstrap carries no copy of the grammar or mint law.

The halves have different credential laws: the **charts half is anonymous**
(the forge helm index answers 200 unauthenticated, [R9-4]) and completes with
zero credentials — `--only charts` needs only `FORGE_SERVER_URL`. The
**containers half is credential-bounded** (§R5: both registries answer 401
anonymously): it dies naming `FORGE_PUSH_TOKEN` or `GHCR_TOKEN` if either is
missing. Nothing is fetched or minted until every value the requested half
needs is present (no silent partial).

## Fire sequence

```bash
git clone <instance repo URL> && cd <repo>   # origin = the instance
export FORGE_SERVER_URL=<scheme://forge-host>
export GHCR_SERVER_URL=<scheme://ghcr-host>
export FORGE_PUSH_TOKEN=<forge read PAT>
export GHCR_TOKEN=<ghcr read PAT>

bash scripts/cf159-tag-bootstrap.sh --only charts --dry-run    # read the plan
bash scripts/cf159-tag-bootstrap.sh --only charts              # charts half
bash scripts/cf159-tag-bootstrap.sh --only containers          # containers half
bash scripts/cf159-tag-bootstrap.sh                            # or all at once
bash scripts/cf159-tag-bootstrap.sh --only charts              # RE-RUN: idempotence check
```

`--dry-run` resolves the marker, fetches, and prints the mint plan on stdout
(the word `dry-run` names every candidate row) while creating zero refs on
either side — the documented first step. Read it: the candidate list is what
the ledger will hold.

stdout is the machine table — one `status <tag> <detail>` row per candidate
(`minted`, `skipped`, `failed`, or `dry-run`); announces ride stderr. The
re-run must answer rc 0 with every row `skipped` (equal peel = credit already
recorded, nothing pushed): that is the D71 idempotence proof.

## What the statuses mean

- `skipped not-on-disk` — an index entry with no `charts/<name>` dir (index
  keys carry the Chart.yaml name, so a dir-named chart legitimately misses).
  First-fire covers it; no seed.
- `skipped no-calendar-tag` — an image with no `yy.mm.N` on either registry;
  first-fire covers it; no seed.
- `skipped mixed-lineage` — a candidate tag already exists but peels at a
  different sha than the current marker. This is the normal state AFTER the
  fans start minting above the seed floor (or after the marker moved between
  runs): tags are immutable (D66 ruling 1), the bootstrap never moves one,
  the announce names the object, and the run continues green. Seed is a
  floor, never a ceiling.
- `failed refused-by-mint` — the C23 helper's grammar/immutability guard
  refused the candidate (e.g. a grammar-invalid name or a divergent tag
  push). Loud by design; the run exits non-zero and the named object stays
  first-fire territory.

## Ruling 7: the bootstrap IS the tag-protection probe

D66 ruling 7: the FIRST tag push on the instance is the observation — the
docs say a Forgejo instance with NO tag-protection rule lets the Actions
identity create tags ([R9-16]); an EMPTY allow-list blocks everybody. The
bootstrap's first `minted` push is that first push, under the owner
credential, in a planned run — so a block here is caught deliberately, not
blind by a live fan.

- **Push blocked** (the mint step dies on tag protection): the fix is the
  instance leg — Settings -> Actions -> Tags: add an allow rule covering the
  pushing identity. **Zero repo change**; the lane never carries a fallback.
  Then re-run the bootstrap (idempotent) until green.
- **Push green**: there is nothing to mint on the instance side; record the
  observation and move on.

### Observation log (fill at fire time; the coord mirrors it into DECISIONS)

| date | instance | first push outcome | action taken |
|---|---|---|---|
|  | prod |  |  |
|  | dev (post-C28) |  |  |

## Verify after seeding

```bash
git ls-remote --tags origin | wc -l                       # seeds landed (~75 charts + images)
git ls-remote origin 'refs/tags/charts/home-assistant/*'  # per-object spot check
git rev-parse refs/tags/charts/home-assistant/<ver>^{commit}  # == marker sha at fire time
```

The machine witness is the C25 shadow comparison: once the charts lane cuts,
each fan announces derived-set vs marker-set; a clean shadow line on the
first fans is the proof the seeds were right. Objects missed by the
bootstrap re-appear there as first-fire, bounded and announced.

## Rollback posture

Nothing to roll back: seeds are additive immutable tags; detection stays
marker-fed until C25/C27, and the marker keeps its authority until C28
(owner deletes the branch only after C28 + >=2 green fans). A surplus seed
costs one harmless surplus version; a missed seed costs one bounded
first-fire.
