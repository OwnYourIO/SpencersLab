# AD-178 · Follow-up card D — read-only rules-drift alert job

Payload for a follow-up card. Nothing here has been written to the board, and no workflow,
PAT or secret was created by this run.

## Card fields

| field | value |
|---|---|
| **Title** | `Forgejo scheduled job: read-only board-rules drift alert (detect, never apply)` |
| **Destination** | **Inbox (Backlog swimlane — re-resolve the id via `list_lists` at use time)** |
| **Labels** | `Pipeline: Context`, `Provider: Local`, `Bucket: Context` — the parent's labels **minus `Research`** |
| **`parent_id`** | `b6cg9XYGMe8MqLWF8` (AD-178) |
| **`fixes` edge** | drawn **on the child**, child → AD-178 |
| **`Priority`** | **left unset** |
| **Checklists** | **none added, nothing ticked** — C01's law. |
| **Description** | below, ready to paste |

## Description (ready to paste)

### What it is

A **scheduled, read-only** Forgejo Actions job that reads the AI-Dev board's rules, diffs
them against the rules artifact committed in this repo, and **alerts on drift**. It
detects. It **never applies** — no write call of any kind, in any branch of the code.

The job exists because drift is not hypothetical. On this very ticket, `CARD.yaml`'s live
Services list contains **`CurateForest.com`** while the repo's canonical spelling is
**`CuratedForest.com`** (the exact directory basename, shared verbatim by the `Repo:`
table and the Services fixed-extra set). Those checklists were provisioned by the **live
`createCard` rule**, so the mismatch is direct evidence that **the live rule bytes differ
from the repo spec** (D9c). Nothing notices today.

### Why detect-only is the honest shape

R1 Q4 established what REST can and cannot do for rules:

- **can**: read rules (`GET /api/boards/:id/rules`), read the whole board **including
  rules with their extras** via the board export (`GET /api/boards/:boardId/export`,
  extras travel with their rule) [S20], pause/resume, and CRUD **single-action** rules;
- **cannot**: write a multi-action rule — `POST` destructures only `{title, trigger,
  action}`, so `extraActionIds` have no write path (D9b(1)).

So a job that could *apply* the artifact cannot be written over REST at all today, and
the route that could (DDP, card A) is protocol-risk the owner has not authorised an agent
to hold. Detect-only is therefore not a timid subset of the idea; **it is the only part
that is both buildable now and safe unattended**: a scheduled job with board-write rights
would silently overwrite hand edits made in the UI, which is how a "fix" becomes an
outage of the provisioning rule set.

**Alert, never apply.** The job's contract in one line: read → normalise → diff → report →
exit. If the diff is non-empty, a human decides which side is right.

### The gate, and it is an owner act before any code

- A **`wkp_` read-scoped personal access token** — `scope: read`, **AI-Dev board only**,
  and **expiring** (set an expiry; a never-expiring read token in CI is a slow leak).
- Minting it is an **owner-minted UI act**: WeKan → My Security → New token. No agent in
  this repo can mint it, and this ticket mints nothing.
- It is stored as a **Forgejo Actions secret** (repo scope, per this repo's convention
  that variables and secrets are repo-scoped per instance, never instance-global). The
  token **never appears in a workflow file, a log line, or a diff**; the workflow reads it
  from the secret context only.
- If the token is missing, the job **fails closed** — it reports "no read token, not run"
  and exits non-zero, rather than skipping green. A silently-skipped drift job is the same
  as no drift job (and this ticket has caught enough vacuous controls to name that class).

### The `.forgejo` workflow surface

- One new workflow under `.forgejo/workflows/`, on a `schedule:` trigger (daily is enough;
  drift is measured in days).
- Its guards are **ROLE membership, never instance URLs**, per this repo's convention:
  a `contains()` membership test over the `ROLE` Actions variable. Whether an unset `ROLE`
  widens or narrows is a **per-file, deliberate choice** — this job reads a production
  board, so it should **narrow on unset** (fail closed), the way `main-sync.yaml`,
  `renovate.yaml`, `build-charts.yaml` and `builder-bootstrap.yaml` do, and *not* the way
  `build-containers.yaml` widens.
- The board URL and token come from variables/secrets; **no instance URL literal** in the
  workflow, matching the convention the container workflows follow.
- Its steps: fetch `GET /api/boards/:id/rules` (or the export), canonicalise both sides
  (sort, key-normalise — the same normalisation `scripts/provision-board.py` uses for its
  diff), compare against the tracked artifact
  `board-rules-v<version>-<vocab>.json` (this ticket's instance is
  `board-rules-v12.99-research-rounds.json`; the deployed pin is **12.99**), print a
  per-rule diff summary, and alert.
- Alert channel is the owner's choice; the repo already has a working Home Assistant notify
  path used by pipeline alerts, so a drift alert can ride the same mechanism.

### Explicitly outside this ticket

- **Outside the checked `agent context` service on AD-178.** The card's Services checklist
  ticks `agent context`; this job is CI surface plus a secret plus a token — a different
  service, and that is exactly why ruling 11 sent it to its own card instead of a chunk.
- Outside the vocabulary work: this job reports drift on whatever the artifact says; it
  does not decide what the rules *should* be. That is C02/C04's vocabulary and the owner's
  artifact.
- Outside card A: the drift job needs **no DDP**. If card A later ships, the drift job
  still reads over REST, because reads are proven and writes are what carries risk.
- Not a sync: the day someone wants `apply`, that is a new card with an owner-approved
  write path, a scratch-first proof, and a rollback story — not a flag on this one.

## Provenance for the description

- `DECISIONS.md` **round-1 rulings table, row 11 (L57)** — "Rules-drift alert job →
  **follow-up card** — needs a read-PAT; outgrows this ticket."
- `DECISIONS.md` **D9c** — the live-vs-spec drift proven from this card's own dump
  (`CurateForest.com` vs the canonical `CuratedForest.com`), with its stated consequence:
  regenerate the artifact and reconcile it against a fresh `list_rules` read.
- `DECISIONS.md` **D9b(1)** — multi-action rules are readable but not writable over REST
  (`extraActionIds` have no write path; `POST` takes `{title, trigger, action}`), which is
  the technical reason the job is detect-only and not sync-capable.
- `RESEARCH.md` **§R1 (L61), [S20][S21]** — the readable surfaces: rules, the board export
  carrying full rules-with-extras, and the import route being a *new board*, not a
  reconcile.
- `RESEARCH.md` **§R3 Q4(c) (L394)** — the DDP-vs-REST risk framing that keeps writes out
  of an unattended job.
- `AGENTS.md` (Hard rules) — Forge Actions guards are **ROLE membership, never instance
  URLs**, deliberately per-file polarity; repo-scoped variables and secrets; no URL
  literals in workflows.
- `scripts/provision-board.py` + `skills/wekan-board-provision/SKILL.md` — the existing
  offline "canonical JSON in git, explicit apply step" engine whose normalisation and
  diff philosophy this job reuses read-side.

## Files the card will touch

| file | change |
|---|---|
| `.forgejo/workflows/<name>.yaml` | **new** — scheduled read, diff, alert; ROLE-guarded, fail-closed |
| Repo Actions secret + variable | the `wkp_` read token and the board id/URL (owner-minted, owner-stored) |
| `scripts/` (its own script, owned by that card) | read + normalise + diff + alert; **no write call** |
| `skills/wekan-board-provision/SKILL.md` | a pointer that drift is now watched, and by what |

## Validation the card runs

```bash
# 1. the workflow is inert by construction: no write verb anywhere in it or its script
git grep -nE "POST|PUT|PATCH|DELETE" -- .forgejo/workflows/<name>.yaml scripts/<name>.py
# a hit on the board API is a defect: the job may only read. Record the grep output.

# 2. ROLE guard present, and it narrows on unset
git grep -n "ROLE" -- .forgejo/workflows/<name>.yaml

# 3. no secret or URL literal
git grep -nE "wkp_|https://[a-z0-9.-]+\.spencerslab\.com" -- .forgejo/workflows/<name>.yaml
# a literal token or instance URL here is a finding, not a style nit

# 4. dry run against the live board, read-only, from a laptop or a dispatch
curl -s -H "Authorization: Bearer $WEKAN_READ_TOKEN" \
  "https://<board-host>/api/boards/<ai-dev-board-id>/rules" | python3 -m json.tool | head -40
python3 scripts/<name>.py --diff-only --artifact .agents/plans/<ticket>/board-rules-v12.99-research-rounds.json
# expected: a diff report, exit 0 when clean, non-zero (or alert) when drifted, and zero
# board mutations — verified by re-reading the rules and comparing hashes.

# 5. fail-closed proof: run it with the secret unset and confirm it exits non-zero
#    naming the missing token, rather than reporting success.
```
