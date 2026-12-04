# Tag-bootstrap runbook — contingency-only seed of the per-object tag ledger (cf-159 C24)

**STATUS: CONTINGENCY-ONLY — prod does not run this, and no run is owed.** The owner
ruled on 2026-12-04 (D78, verbatim: "I'm not going to run it and will let the first
run build everything.", and of the containers lane: "This should similarly correctly
initialize on first run."). Every lane self-initializes on its first real fan:

- **detect** — an object with no tag lineage enters the changed set, announced: the
  C23 helper prints `changed: <root>/<obj> no tag - first-fire, the object enters the
  set (no tag = never built)`, and the charts detect adds
  `::warning::no-ledger bootstrap-gap charts/<dir> — no tag lineage yet, deriving from
  tree+stamp this fire (D69, bounded)`.
- **version** — with an empty lineage the version comes from the tree plus the run's
  clock stamp (the byte-identical pre-refactor bump output; the D78 t25 battery).
- **mint** — that fan's own publish step then writes the object's first ledger tag:
  `publish-tag` → `Mint per-object tags at the bump commit` (charts, peeling at the
  bump commit), `tag the release in the ledger` (containers, peeling at the event
  sha), `mint state tags` (coder, state only — template versions stay sha-named).

The seed this script would have written therefore arrives from the fan that needs it,
and no seeding step precedes anything. `scripts/cf159-tag-bootstrap.sh` and its 16-leg
suite stay in tree unconsumed: no workflow references them and no agent runs them.

## The seed peel is a retired ref (D71's prerequisite, dead in the tag era)

The script's first step reads `refs/heads/ci/last-built` on origin and dies naming it
when it does not resolve: D71 ruled that every seed peel at the sha the fan was
complete at. That ref is retired state — its writer was deleted on 2026-12-04 (cf-159
C28, D81) and no workflow reads or writes it any more; deleting it instance-side is
the owner's leg. Both worlds follow from that:

- **Ref already deleted** — the script exits non-zero naming the ref and mints
  nothing. That refusal is the right answer: no fan-complete sha exists to seed at,
  and the first-fire path above needs no seed.
- **Ref still present** — its sha no longer advances, because its writer is gone. A
  seed then peels at a frozen commit older than the tip, so the next detect diffs
  from an older base and over-includes: surplus rebuilds, never a missed one (the
  seed is a floor, D71). It still buys nothing a first fan does not do itself.

The narrow honest use left: **an instance that still carries the marker ref, whose
owner wants the ledger pre-seeded instead of paying a full-set first build** — the
dev-instance fire after C28 (D74) is that shape. This script is NOT a repair tool for
a broken lineage: an object whose lineage is missing or stale re-enters the next
changed set on its own (`no tag = never built`, or a non-empty path-scoped diff) and
re-mints, which is the designed self-heal. The script is the allow-listed marker
reader of the C28 dead-vocabulary sweep and it retires with the ref.

## Prerequisites (a contingency fire)

- A workspace clone of the instance repo at a quiet tip, `origin` = that instance
  (tags are per-instance refs). The script runs at the clone root and pushes seeds to
  `origin` with the owner's own identity — not the Actions identity, which matters in
  the tag-protection section below.
- The instance still carries `refs/heads/ci/last-built` (per the section above, once
  it is gone this script cannot run).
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

## Fire sequence (owner-run, contingency)

```bash
# owner-run, at the root of the clone whose origin is the instance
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

`--dry-run` resolves the seed peel, fetches, and prints the mint plan on stdout (the
word `dry-run` names every candidate row) while creating zero refs on either side —
the documented first step. Read it: the candidate list is what the ledger will hold.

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
- `skipped mixed-lineage` — the candidate tag already exists and peels at a
  different sha than the seed peel this run resolved: a fan has minted above the
  floor (or, while the seed ref still existed, it advanced between runs). Tags are
  immutable (D66 ruling 1), the script never moves one, the announce names the
  object, and the run continues green. Seed is a floor, never a ceiling.
- `failed refused-by-mint` — the C23 helper's grammar/immutability guard
  refused the candidate (e.g. a grammar-invalid name or a divergent tag
  push). Loud by design; the run exits non-zero and the named object stays
  first-fire territory.

## Tag protection (D66 ruling 7) — the observation lives on the first fan

The probe this section used to own moved to the fan side (D78, 2026-12-04): the first
tag push on an instance is a live fan's mint step — `Mint per-object tags at the bump
commit`, `tag the release in the ledger`, or `mint state tags` — running under the
Actions identity. A Forgejo instance with NO tag-protection rule lets that identity
create tags ([R9-16]); an EMPTY allow-list blocks everybody. If the instance blocks
creation, the mint step dies LOUD (the D76 die-loud family) and the lane goes red —
the designed shape, and the fix is instance-side only: Settings → Actions → Tags, add
an allow rule covering the Actions identity. Zero repo change; no lane carries a
fallback, and the lane code stays correct awaiting tags.

A contingency bootstrap fire probes nothing here: its pushes ride the owner
credential, not the Actions identity, so a green bootstrap says nothing about what a
fan may create.

## Observation log

Never fired. The prod fire was retired by ruling before it happened (D78 — a designed
non-fire), so there is no first-push observation to record and none is owed: the
ruling-7 answer comes from the first real fan's mint step.

| date | instance | first push outcome | action taken |
|---|---|---|---|
| — | prod | never fired — designed non-fire (D78, 2026-12-04) | none owed; the tag-protection read rides the first fan's mint step |
| — | dev | not fired — contingency only (D74, and D78 retired the pre-seed) | — |

## Verify after a contingency seed

```bash
# owner-run, in the clone used for the seed
git ls-remote --tags origin | wc -l                       # seeds landed (~75 charts + images)
git ls-remote origin 'refs/tags/charts/home-assistant/*'  # per-object spot check
git rev-parse refs/tags/charts/home-assistant/<ver>^{commit}  # == the seed peel this run resolved
```

The witness is the ledger plus the announce channel: once an object carries a
lineage, later fans stop printing its `no-ledger bootstrap-gap` warning and its own
calendar tag advances per published version. The derived-versus-marker shadow line
this section used to name is gone — that scaffolding was deleted with the marker on
2026-12-04 (cf-159 C28, D81), so no marker set exists to compare against. Objects with
no lineage show up as first-fire, bounded and announced.

## Rollback posture

Nothing to roll back: seeds are additive immutable tags, and the lanes read only their
own tag ledger (the marker rollback belt was retired 2026-12-04, C28/D81 — recovery
for any ledger doubt is the next fan, never a branch). A surplus seed costs one
harmless surplus version; a missing seed costs one announced first-fire.
