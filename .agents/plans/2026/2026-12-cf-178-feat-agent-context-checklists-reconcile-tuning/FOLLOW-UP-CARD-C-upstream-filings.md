# AD-178 · Follow-up card C — the two upstream filings, both proven never filed

Payload for a follow-up card. Nothing here has been written to the board, and **nothing
has been filed upstream** — filing is a GitHub account act and stays with the owner.

## Card fields

| field | value |
|---|---|
| **Title** | `Upstream WeKan: file the 3-token checkListId fix + the extras-over-REST request (both proven never filed)` |
| **Destination** | **Inbox (Backlog swimlane — re-resolve the id via `list_lists` at use time)** |
| **Labels** | `Pipeline: Context`, `Provider: Local`, `Bucket: Context` — the parent's labels **minus `Research`** |
| **`parent_id`** | `b6cg9XYGMe8MqLWF8` (AD-178) |
| **`fixes` edge** | drawn **on the child**, child → AD-178 |
| **`Priority`** | **left unset** |
| **Checklists** | **none added, nothing ticked** — C01's law (no checklist is created for these cards, and no item is ticked on their behalf). |
| **Description** | below, ready to paste |

## Description (ready to paste)

### Filing 1 — the three-token `checkListId` typo (gates rule-native auto-tick for everyone)

**The defect.** WeKan's rule engine builds a checklist-item selector with the key
`checkListId` (capital **L**) while stored checklist items are keyed `checklistId`. The
cache lookup is a pass-through with no key normalisation, so the selector can never match
and `checkItem` / `uncheckItem` are **silent no-ops**. Rule-driven ticking therefore does
not work on **any released WeKan**, and it fails without an error anywhere.

**Exact anchors, re-verified at `main@45a5e973eb`:**

| file | line | what |
|---|---|---|
| `server/rulesHelper.js` | **L1075** | `checkItem` → `ReactiveCache.getChecklistItems({title, checkListId: …})` |
| `server/rulesHelper.js` | **L1086** | `uncheckItem` → same misspelled key |
| `server/notifications/storedRulePlans.js` | **L1747** | the same typo in the durable-plan capture |

Stored items use `checklistId` (`models/checklistItems.js` schema, L55) and
`getChecklistItem` is a pass-through to `findOneAsync` with no key normalisation
(`imports/reactiveCache.js` L127-130). **The fix is three tokens**: `checkListId` →
`checklistId` at those three sites. It changes no behaviour except that the two actions
start working. Note for the issue text: `addChecklistWithItems` already inserts items with
the correct key (`rulesHelper.js` L1113–L1128, R1's span at [S11]; R3's [T5] records the
same block as L1113–L1132 — the two research rounds disagree on the END line and neither
re-read it after the other, so quote the start and say "the `addChecklistWithItems`
handler" rather than pinning a span the reader may find four lines short), so the correct
spelling is in the same file as the wrong one.

**Why nobody has fixed it:** it was searched for and never found, because nobody filed it.

### Filing 2 — accept `extraActions` on `POST/PUT /api/boards/:id/rules`

**The gap.** The REST rule endpoints destructure only `{title, trigger, action}`. A
multi-action rule — the board's `createCard` rule, which provisions the five standard
checklists, is exactly that shape — can be **read** over REST but not **written**: its
`extraActionIds` have no write path. So the only way to author one is the UI, which is a
browser session and cannot be part of a pipeline.

**The ask:** let `POST/PUT /api/boards/:id/rules` accept `extraActions`, implemented by
reusing the same `rules.createRule` + `addPart` logic the UI already drives, so REST and
UI cannot diverge. Estimated at **~30–60 lines upstream**. The natural audience is the
maintainer team that shipped **#5536 / #6472 / #4294** precisely to centralise rule writes
server-side.

**And say this out loud in the filing:** *landing this request **retires card A's DDP
leg**.* It is the planned exit ramp from protocol risk — a hand-rolled DDP client inside a
production MCP server is a dependency we would rather not own, and a REST field is. If
upstream accepts `extraActions`, the DDP module goes away and the two verbs keep their
signatures with a REST implementation underneath.

**Independent halves.** Upstream can fix *application* and *ticking* separately, and they
do not substitute: **extras-over-REST never fixes `checkItem` execution**, and the typo
fix alone does not make extras writable over REST. Both filings, or the board stays where
it is.

### The searched-and-empty evidence, verbatim (so nobody re-searches)

R1 **[S15]**, 2026-12-06:

> GitHub searches today: `repo:wekan/wekan checkListId` → 14 hits, **none** reporting this
> (closest #6816 checklist-delete cascade, #1396 2017 route paste — both unrelated);
> `is:pr checkItem` → **0 PRs**; commits touching `server/rulesHelper.js` since 2026-11-11
> are two unrelated fixes (`ee24453d` role-refused skip, `f23695cc` scheduled-rule author).
> SearxNG sweep found no outside-GitHub report or fix **[S16]**.

R3 **Q4(c)**, same day, **[T24]**:

> Searched today [T24]: `repo:wekan/wekan "rules api" in:title` → **0**; `extraActions` →
> **0**; open `rule REST` → **0**; body search `REST rules` → 31 hits, top-10 all
> unrelated; the `checkListId` typo remains unfiled (R1 [S15]). **The REST-extras gap has
> never been asked upstream.**

Source URLs are recorded in `RESEARCH.md`'s source list ([S15] is the three GitHub API
search endpoints and the `rulesHelper.js` commit query; [S16]/[T24] are the SearxNG sweeps
and the re-confirming GitHub queries). Both lanes closed: **unfiled, unfixed, no PR, no
ETA.** Re-searching before filing wastes an hour and will return the same zeros.

### Two prior owner deferrals, stated so this is not a surprise

The typo filing is **twice-deferred owner territory**: the wekan-v12-upgrade ticket
(2026-10-26) and **cf-124 D18** ("leave it", no issue filed). This card does not re-litigate
that ruling — it puts the decision back with the owner with the cost now stated precisely:
three tokens, and every WeKan install with rule-driven checklist actions stays broken
until it is filed. Whether to file is the owner's call, as it has been twice before.

### What this card is NOT

- Not "investigate whether it is filed" — it is proven not filed, above.
- Not permission for anyone in this repo to open a GitHub issue: filing needs a GitHub
  account and an owner's decision to speak for this deployment.
- Not card A: the DDP leg ships regardless of whether either filing lands, and card A's
  caveat (auto-tick stays impossible) is unchanged by filing 2 and removed only by
  **filing 1 landing**.

## Provenance for the description

- `RESEARCH.md` **§R1 verdict (L10)** — three spots, `main`-verified, unfiled, unfixed;
  auto-tick impossible on any released WeKan **[V]**.
- `RESEARCH.md` **§R1 (L36, L40)** — the typo mechanics with its file/line anchors and the
  **[S15]/[S16]** searched-and-empty block quoted above.
- `RESEARCH.md` **§R3 Q4(c) (L394)** and **[T24] (L444)** — the REST-extras search results
  quoted above, the ~30–60 line estimate, the #5536/#6472/#4294 maintainer context, and the
  "application and ticking are fixed independently" warning.
- `RESEARCH.md` **§R3 (L351)** — the typo re-verified at `main` the same day R3 ran
  ("same anchors R1 recorded hours ago"), which is why both filings cite one revision.
- `DECISIONS.md` **round-1 rulings table, row 12 (L58)** — the owner's ruling: *upstream
  `checkListId` + extras-over-REST filings → **on the card**; both proven never-filed*.
- `DECISIONS.md` **round-1 rulings table, row 13 (L59)** + **D12** — Route A carries the
  caveat that ticking stays impossible, which is precisely what filing 1 changes.
- `RESEARCH.md` **§R1 open question 2** and **cf-124 D18** — the twice-deferred owner call.

## Validation the card runs

Filing is a human act in a web UI, so the card's checks are about the *payload of the
filing*, not about CI:

```bash
# 1. the three anchors still exist at the revision cited (re-read, do not trust the card)
git grep -n "checkListId" -- .agents/plans/*/RESEARCH.md      # the record
# upstream (owner's browser or a fetch): server/rulesHelper.js L1075 + L1086,
# server/notifications/storedRulePlans.js L1747 at main@45a5e973eb or its current tip.

# 2. the filing text carries: the three file:line anchors, the correct-vs-wrong key pair,
#    the schema line (models/checklistItems.js L55), the pass-through (reactiveCache.js
#    L127-130), and one line saying the fix is three tokens.

# 3. nothing was applied locally: this repo pins its WeKan image and carries NO private
#    patch for this defect. A hit here would mean someone patched around an upstream
#    filing, which is exactly what the owner's twice-deferred ruling declined to do.
git grep -rn "checkListId" -- containers charts services
# expected: no matches, exit status 1. A match is a finding to report, not to accept.

# 4. after the owner files: record BOTH issue URLs on this card and in the ticket folder.
#    An unfixed-but-filed state is a result; an unrecorded filing is not.
```
