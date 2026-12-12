# GENERATION-DIFF — cf-196 branch vs `origin/main` (AD-178): the two checklist VOCABULARY generations

Written 2026-12-11 by `agent-explore` (read-only scout) for the owner's merge ruling on PR #250.
Nothing outside this ticket folder was written; no board write; no git state change (`git merge-tree
--write-tree` writes objects only; no checkout/merge/rebase/fetch of refs was performed).

Measured state:

| ref | sha | note |
|---|---|---|
| branch `cf-196-feat-board-rules-write-access` (HEAD) | `e5a0c308a` | cf-196 closeout tip; PR #250 open, `mergeable: false` (STATE.json `forge`) |
| `origin/main` | `9ee06a056` | carries AD-178 (`8992d3953`, merged 2026-12-08 23:26) |
| merge base | `5b968ceb7` | `git merge-base HEAD origin/main` |
| merge dry-run | tree `0b8114762ea49c49f5193596dfea4c06c58da234` | `git merge-tree --write-tree origin/main HEAD` → **18 conflicted files, 76 conflict hunks** (70 unique — `.opencode/skills/*` mirror `.rulesync/skills/*`; `AGENTS.md` mirrors `.rulesync/rules/overview.md`) |

Three things the owner should know before reading the tables:

1. **Live-board truth, re-read fresh today (2026-12-11, read-only `dev-boards`):** the ENABLED
   createCard rule `KXjnRdcYeYMyrHa6q` "Std checklists + defaults (v12.78 · kickoff merged)"
   still carries the **kickoff-merge generation** — Lifecycle 12 ending `…Single Session, Follow-up
   cards created, Human in the Loop`, HITL its own 9, `Model(s)`→`Qwen Dense` one `checkItem`,
   Services tail `CuratedForest.com`. The board is byte-identical to the 2026-12-09 read in
   EXPLORE §12 (same 5 `Std checklists…` rules, same ids, 24 rules total) — **AD-178's
   research-rounds artifact has never been imported.** The branch artifact is byte-equal to that
   live rule on all five checklist strings (§2.3).
2. **A plain `git merge` does NOT leave the choice to the resolver where it matters most.** Where
   the two generations overlap line-for-line, git merges main's shape **silently** — no conflict
   marker. That is true of `LIFECYCLE_ITEMS` itself, the three schema-2 fixtures' payloads, the
   Stage map's Pre/Post rows and main's deletion of the two trailing stage rows (§3.3). Resolving
   only the 76 visible hunks to one side still lands main's vocabulary in those places.
3. **AD-178's non-vocabulary work (the `Creation` law, the concurrency cap + `Pipelines` pickup
   filter, the current-model duty, the alias-route model law, the PR-transport rows, the seven new
   `cf178-*` suites, `fe2b7fec7`'s Forgejo gate migration) rides whichever vocabulary wins** —
   except at the points listed in §4.1 where AD-178's tuning *hard-pins* the vocabulary.

---

## 1. Side-by-side enumerations

### 1.1 `scripts/provision-board.py` — the engine constants

`origin/main` (`git show origin/main:scripts/provision-board.py`, :99-114):

```python
LIFECYCLE_ITEMS = [
    "Kickoff (rename + worktree)",
    "Exploration",
    "Agent Decides Research",
    "Pre Plan Research",
    "Planning",
    "Post Plan Research",
    "Test Writing",
    "Chunk Development",
    "Chunk Review",
    "Final Review",
    "Deployment",
    "Single Session",
]
# Lifecycle minus its leading stage: every stage a run can pause AFTER.
HITL_ITEMS = LIFECYCLE_ITEMS[1:]
```

Branch working tree (`scripts/provision-board.py:96-120`):

```python
LIFECYCLE_ITEMS = [
    "Kickoff (rename + worktree)",
    "Exploration",
    "Agent Decides Research",
    "Planning",
    "Test Writing",
    "Chunk Development",
    "Chunk Review",
    "Final Review",
    "Deployment",
    "Single Session",
    "Follow-up cards created",
    "Human in the Loop",
]
HITL_ITEMS = [
    "Exploration",
    "Agent Decides Research",
    "Planning",
    "Test Writing",
    "Chunk Development",
    "Chunk Review",
    "Final Review",
    "Deployment",
    "Single Session",
]
```

Merge base `5b968ceb7` for reference: `LIFECYCLE_ITEMS` = the cf-124 **13** names (`Session
Rename`, `Worktree Creation` leading … `Follow-up cards created`, `Human in the Loop` last),
and **no `HITL_ITEMS` at all** — `"Human in the Loop": {"items": LIFECYCLE_ITEMS, …}` aliased the
same constant. Both sides independently replaced the two leading names with
`Kickoff (rename + worktree)` (identical text, so it merges with no conflict).

### 1.2 Every other checklist constant — identical on both sides

`CHECKLIST_SPEC` (`provision-board.py`) — **Services**: 19 items, byte-equal on both sides, tail
`"CuratedForest.com"` (engine side was already correct at base; EXPLORE §2). **Type**: 7 —
`feat, bug, debug, dep, refactor, chore, docs`, equal. **Model(s) items**: `Qwen Large, Qwen Dense,
Qwen Flash, Local (gpu-ai)`, equal. The only `CHECKLIST_SPEC` difference:

| key | branch | `origin/main` |
|---|---|---|
| `CHECKLIST_SPEC["Model(s)"]["checked"]` | `["Qwen Dense"]` | `[]` |
| `CHECKLIST_SPEC["Human in the Loop"]["items"]` | `HITL_ITEMS` (own literal list) | `HITL_ITEMS` (= `LIFECYCLE_ITEMS[1:]`) |

### 1.3 Name-level difference table (Lifecycle / HITL)

| # | branch Lifecycle (12) | main Lifecycle (12) | difference |
|---|---|---|---|
| 1 | Kickoff (rename + worktree) | Kickoff (rename + worktree) | same |
| 2 | Exploration | Exploration | same |
| 3 | Agent Decides Research | Agent Decides Research | same |
| 4 | Planning | **Pre Plan Research** | main INSERTS before `Planning` (AD-178 ruling 2, reinstating the pair cf-124 retired) |
| 5 | Test Writing | Planning | shift |
| 6 | Chunk Development | **Post Plan Research** | main INSERTS after `Planning` |
| 7 | Chunk Review | Test Writing | shift |
| 8 | Final Review | Chunk Development | shift |
| 9 | Deployment | Chunk Review | shift |
| 10 | Single Session | Final Review | shift |
| 11 | **Follow-up cards created** | Deployment | main DROPS (AD-178 ruling 3: "follow-up creation follows the request") |
| 12 | **Human in the Loop** | Single Session | main DROPS (it is the mirror checklist's own name) |

| HITL | branch (9) | main (11) | difference |
|---|---|---|---|
| content | `Exploration … Single Session` | `LIFECYCLE_ITEMS[1:]` = `Exploration … Single Session` **plus `Pre Plan Research` and `Post Plan Research`** | main adds 2; no removals, no renames, order preserved |
| shape | literal list, independent of Lifecycle | derived slice — "the two lists differ BY DESIGN and must never be collapsed onto one constant" (main's own comment) vs "kickoff plumbing and the two meta items are not human stops" (branch's) | both agree kickoff is not a stop; they differ on the two meta items and the research pair |

**No rename exists between the generations** — every difference is an insert (2) or a drop (2),
plus the `Model(s)` default-check posture.

### 1.4 The boards skill — `Board facts` / Stage map / Blank defaults (verbatim, `.rulesync/skills/boards/SKILL.md`, mirrored in `.opencode/skills/boards/SKILL.md`)

**Lifecycle bullet — main:**

> `Kickoff (rename + worktree)` | `Exploration` | `Agent Decides Research` | `Pre Plan Research` |
> `Planning` | `Post Plan Research` | `Test Writing` | `Chunk Development` | `Chunk Review` |
> `Final Review` | `Deployment` | `Single Session`: the stages THIS card runs, in card order
> (`Kickoff (rename + worktree)` first, `Single Session` last) … `Pre Plan Research` and `Post Plan
> Research` are the owner's 2026-12-06 reinstatement of the pair cf-124 retired … the Stage map's
> Blank defaults section names its eight default stage names, the same nine legs as before (D16) …
> (the createCard rule carries no `checkItem` extras — see the Model(s) note)

**Lifecycle bullet — branch:**

> `Kickoff (rename + worktree)` | `Exploration` | `Agent Decides Research` | `Planning` | `Test
> Writing` | `Chunk Development` | `Chunk Review` | `Final Review` | `Deployment` | `Single
> Session` | `Follow-up cards created` | `Human in the Loop`: the stages THIS card runs, in card
> order (`Kickoff (rename + worktree)` first, `Human in the Loop` last; `Single Session` kept by
> the OQ6 ruling) … The merged leading gate consumes as BOTH leading kickoff gates together (the
> 2026-11-30 owner ruling) … the Stage map's Blank defaults section names its nine stages (D16) …
> (the createCard rule's checklist extras stay DORMANT until the upstream WeKan fix — see the
> Model(s) note)

**Model(s) bullet** — main: "provisions these four options and **NOTHING arrives checked**: the
visible check is the human's to set (the Creation law above), and this generation's rule imports
carry no `checkItem` extra at all". Branch: "Default selection: `Qwen Dense`. How the check lands:
agents creating cards pass `default_checked` … the board's multi-action createCard rule carries the
checkItem extras, but they are DORMANT until WeKan fixes the broken checkItem rule action upstream
(`checkListId` field typo, present v12.64→main)".

**Blank defaults — main (eight-name wording):**

> … the standard default loop — `Kickoff (rename + worktree)`, `Exploration`, `Agent Decides
> Research`, `Planning`, `Test Writing`, `Chunk Development`, `Chunk Review`, `Final Review` — the
> **eight names that cover the same nine legs** D16/OQ2 always defaulted (the 2026-11-30 kickoff
> merge folded the two leading gate names into one; no leg was dropped) …

> **Four members** never enter the default stage list. `Deployment` and `Single Session` are
> OPT-IN … The reinstated `Pre Plan Research` and `Post Plan Research` stay outside it because the
> default's `Agent Decides Research` decides their timing for it …

**Blank defaults — branch (nine-stage wording):**

> … the standard default loop — `Kickoff (rename + worktree)` (the merged `Session Rename` +
> `Worktree Creation` gates, run together), `Exploration`, `Agent Decides Research`, `Planning`,
> `Test Writing`, `Chunk Development`, `Chunk Review`, `Final Review` — the **NINE stages** that
> make today's run-shape the default (D16, OQ2 …) …

> **Two members** never enter the default stage list: `Deployment` and `Single Session` are OPT-IN
> … `Pre Research` and `Post Research` are **not stage names in this generation**, they arrive only
> as the legacy Research checklist's transition timing.

**The two default LISTS are the same eight names in the same order** — the divergence is only the
count word (`nine stages` vs `eight names … nine legs`), the parenthetical naming the two merged
gates, and the two-vs-four exclusion sentence.

**Stage map:** both carry exactly **12 rows** and both merged the two leading rows into one
`Kickoff (rename + worktree)` row (cf-196 D14 and AD-178's ruling 3 converge here). The row TEXTS
differ in wording only (hunk 2 of the boards conflict). The row SET differs: main's carries
`Pre Plan Research` + `Post Plan Research` and has no `Follow-up cards created` / `Human in the
Loop` rows; the branch's is the reverse.

**AGENTS.md / `.rulesync/rules/overview.md`** (generated pair, 1 hunk each) — main: "the
`Kickoff (rename + worktree)` stage and keeps `Single Session` as an opt-in … the `boards` Stage
map's Blank defaults section names its **eight default stage names, the same nine legs** the old
nine-name list covered)". Branch: "the `Kickoff (rename + worktree)` stage — the 2026-11-30 ruling
ran the two gated stages `Session Rename` and `Worktree Creation` together as that one item — …
the `boards` Stage map's Blank defaults section names its **nine stages**".

---

## 2. The two rules artifacts

### 2.1 Where and what

| | branch (tracked, cf-196 C01) | `origin/main` (AD-178 C02) |
|---|---|---|
| path | `charts/wekan/rules/board-rules-v12.99-kickoff-merge.json` | `.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/board-rules-v12.99-research-rounds.json` |
| home law | cf-196 **D11** (owner Q1: "Put it under `charts/wekan/rules`…") + **D12** (owner Q2: pin-honest `v12.99` token). Lane-inert by design: `charts/wekan/` carries **no `Chart.yaml`**, so `scripts/forgejo-tag-state.sh` / `build-charts.yaml` never see it (proved by the new `tests/wekan-board-provision/lane-inert.sh`, 4 ok) | AD-178 V4 **requires** the pointer to sit in the re-issuing ticket's folder: `assert p.startswith(".agents/plans/2026/2026-12-cf-178-"), "the new artifact lands in THIS ticket's folder"` |
| history | `git mv` from `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/board-rules-v12.78-kickoff-merge.json`, with the `CurateForest.com` → `CuratedForest.com` fix applied **before** the move (D3) | new file added by AD-178 |
| README | `charts/wekan/rules/README.md` (branch-only) | none |

### 2.2 Content diff (the two JSONs)

| field | branch | main |
|---|---|---|
| `rules[0].title` | `Std checklists + defaults (v12.78 · kickoff merged)` | `Std checklists + defaults (v12.99 · research rounds, no default check)` |
| `trigger.activityType` | `createCard` | `createCard` |
| `action` | `addChecklistWithItems` Model(s) = `Qwen Large,Qwen Dense,Qwen Flash,Local (gpu-ai)` | identical |
| `extraActions` — `checkItem` | **one**: `Model(s)` → `Qwen Dense` | **zero** |
| `extraActions` — Services | 19, tail `CuratedForest.com` | identical |
| `extraActions` — Type | 7 | identical |
| `extraActions` — Lifecycle | `Kickoff (rename + worktree),Exploration,Agent Decides Research,Planning,Test Writing,Chunk Development,Chunk Review,Final Review,Deployment,Single Session,Follow-up cards created,Human in the Loop` | `Kickoff (rename + worktree),Exploration,Agent Decides Research,Pre Plan Research,Planning,Post Plan Research,Test Writing,Chunk Development,Chunk Review,Final Review,Deployment,Single Session` |
| `extraActions` — Human in the Loop | `Exploration,Agent Decides Research,Planning,Test Writing,Chunk Development,Chunk Review,Final Review,Deployment,Single Session` (9) | same plus the two research names (11) |

### 2.3 Rule title vs the live rule, and "enabled-ness" semantics

- Live re-read 2026-12-11 (`dev-boards.get_rule(TNQJ2BrXenZovngTS, KXjnRdcYeYMyrHa6q)`, read-only):
  `enabled: true`, title `Std checklists + defaults (v12.78 · kickoff merged)`, one `checkItem`
  `Model(s)`→`Qwen Dense`, and **all five `addChecklistWithItems` strings compare EQUAL, byte for
  byte, to the branch artifact** (Services / Type / Model(s) / Lifecycle / Human in the Loop).
  Main's artifact title differs and its payloads differ on 3 legs.
- **Neither artifact carries an `enabled` field.** Enabled-ness is board state, not file state:
  the artifact is modify-only, human-imported via WeKan UI → Rules → Import JSON after a backup,
  and `list_rules` shows what is live. Today: 5 `Std checklists + defaults` rules — 4 disabled
  (`iacQY5QxQbPfzjgjR`, `Wt2CRjuikgde6eFb7`, `sJTNhD7s5HrrPpkTB`, `yQphoJdQWap3iWWRp`) + the enabled
  `KXjnRdcYeYMyrHa6q`; 24 rules total.
- The engine never matches by title: `checklist_extras_drift()` (provision-board.py:293-315) diffs
  the **captured** `checklist_extras` of the snapshot against `CHECKLIST_SPEC`, item ORDER
  significant, `checked` as a bag. The title note in the `RULES_ARTIFACT` comment ("the import
  re-titles its rule and rule-title matching is case-insensitive") is about the human import path,
  and both sides kept it. The capture law is what decides which rule a snapshot represents —
  cf-196 added the clause that the **ENABLED** same-titled rule wins the capture
  (`skills/wekan-board-provision/SKILL.md:111-113`); `origin/main` has no such clause, and EXPLORE
  §0.2 shows why it matters (a capture of the disabled typo'd twin `yQphoJdQWap3iWWRp` reports
  phantom Services drift).
- cf-196 D13 keeps the artifact's internal title byte-stable **precisely because** it equals the
  live rule's title: an import of it is a zero-delta operation. Main's title would land as a
  differently-titled rule alongside the enabled one (Import JSON is append-only — main's own
  cutover text says so: "before importing, the owner removes the stale createCard rule's checklist
  extras (or the rule itself), or the board ends up provisioning two checklist sets per new card").

---

## 3. The 18 conflict files

### 3.1 Conflicted (76 hunks; the two mirror pairs and the AGENTS/overview pair counted once)

| # | file | hunks | why it conflicts | category |
|---|---|---|---|---|
| 1 | `scripts/provision-board.py` | 3 | H1 = the vocabulary comment block above `LIFECYCLE_ITEMS` (main: "reinstated Pre/Post Plan Research … dropped Human in the Loop plus Follow-up cards created … eight stage names"; branch: "research-round names are NOT stage names … HITL its OWN list … extras arrive with ONLY Model(s)→Qwen Dense checked"). H2 = `HITL_ITEMS` derived slice vs literal 9. H3 = `RULES_ARTIFACT` (cf-178 ticket folder vs `charts/wekan/rules/`). The `LIFECYCLE_ITEMS` literal itself **does not conflict** — see §3.3 | vocabulary-shared |
| 2 | `.rulesync/skills/boards/SKILL.md` | 4 | H1 = the Model(s)+Lifecycle+HITL bullets; H2 = the merged `Kickoff` Stage-map row wording; H3 = Blank-defaults paragraph; H4 = Transition + Board-side cutover (incl. the artifact path and, on the branch side, the enabled-rule capture + the `charts/wekan/rules/**` file-grant boundary sentence) | vocabulary-shared |
| 3 | `.opencode/skills/boards/SKILL.md` | 4 | generated mirror of #2 — never hand-edit, regenerates | vocabulary-shared (mirror) |
| 4 | `.rulesync/rules/overview.md` | 1 | the board-coord paragraph's count wording (`nine stages` vs `eight default stage names, the same nine legs`) | vocabulary-shared |
| 5 | `AGENTS.md` | 1 | generated mirror of #4 | vocabulary-shared (mirror) |
| 6 | `skills/wekan-board-provision/SKILL.md` | 3 | H1 = frontmatter description (its own count wording + `Model(s) → Qwen Dense default-checked` vs main's unchecked posture); H2 = the checklist-spec paragraph (12/9 + artifact path vs 12/11 + artifact path); H3 = the import/runbook section (`charts/wekan/rules/` + "file grant is not a board licence" vs cf-178 folder + append-only warning) | vocabulary-shared + placement |
| 7 | `.rulesync/skills/agents-sync/references/permissions.md` | 1 | One giant table-rows hunk: main added the two cf-178 PR-transport rows to the `coord-pr` cell; branch added the cf-196 `edit charts/wekan/rules/**` row text to `board-coord`, `board-coord-local`, `board-coord-pr`, `agent-board`, `agent-card-reconcile`. Nothing vocabulary-shaped — same lines edited by both | incidental (permission matrix; a genuine UNION) |
| 8 | `.opencode/skills/agents-sync/references/permissions.md` | 1 | generated mirror of #7 | incidental (mirror) |
| 9 | `tests/agent-board-coord/agents-md.sh` | 6 | H1-H4 = the c7/t14 scope **admit lists** (main admits cf-178 + cf-179 folders, `charts/litellm/*`, `services/gpu/prod/templates/pg-litellm*.yaml`, `services/monitoring/prod/*`, `.github_old/*`, `.forgejo/workflows/{rulesync,aislop}.yaml`, `.rulesync/rules/00-comments-and-slop.md`, `skills/seaweedfs-debug/*`, the retire-github-actions plan file; branch admits `charts/wekan/*` + its own ticket folder). H5-H6 = the **c9** needles: main pins `'12-item'` + `'eight default stage names'` + `'nine legs'` and REJECTS the literal `nine-stage default`; branch pins `'12-item'` + `'nine stages'` + requires the names `session rename` + `worktree creation` in-window | H1-H4 incidental (union); H5-H6 test-needle (vocabulary) |
| 10 | `tests/agent-board-coord/gate.sh` | 2 | t14 admit list only (same two families of paths) | incidental (union) |
| 11 | `tests/agent-board-coord/rulesync-surface.sh` | 7 | H1 = admit list. H2 = c11 windows: Lifecycle 12-item window content, the nothing-checked default window (main wants `kickoff (rename + worktree)` in-window, branch wants `session rename` + `worktree creation`), the HITL regex (11 names vs 9). H3 = c11 model-route needles: main `route:flash-local` / `route:dense-local` (no id literal), branch `qwen3.8-flash-next-radiance` / `qwen3.8-27b-radiance` + `assume`. H4-H7 = c18 Stage-map completeness: the `Kickoff` row token set (main additionally requires `worktree_create`), and the row-count law (main `len(rows) != len(stage_rows) + 1` exact, branch `len(rows) < 13` floor) | H1 incidental; H2/H4-H7 test-needle (vocabulary); H3 test-needle (AD-178 model-route generation — **forced**, see §3.3) |
| 12 | `tests/agent-narratives/surface.sh` | 1 | One hunk in the `if want n7` block: main's ruling-17 carve (the seven numbered SDLC agents may show ONLY `model:`-row deletions — main deleted them) vs the branch's `boardgrant.py` single-grant checker for `agent-board`. Both re-arm the same arm for their own diff | incidental (union, needs a real rewrite of the block) |
| 13 | `tests/cf96-lifecycle/surface.sh` | 16 | The whole suite's vocabulary pin: header wording (H1), the `STAGES` list (H2-H3 — main also has no `HITL_STOPS` constant, it derives `STAGES[1:]`), t1 parse messages (H4-H6), main's extra negative arm "retired names may not re-enter the Stage map" (H7), t3 HITL law (H8-H10: mirror-minus-kickoff vs own-9), t6 cutover token list (H11-H14: main requires the words `twelve`/`eleven`/`zero`/`checkItem` + the cf-178 path; branch requires `12` + `charts/wekan/rules/…`), t6 mutant controls (H15-H16: main reddens an artifact with a **re-added** `checkItem`; branch reddens one with a **second** `checkItem`) | test-needle (vocabulary + default-check posture) |
| 14 | `tests/wekan-board-provision/checklist-cutover.sh` | 21 | t1 header/artifact wording + `ARTIFACT=` constant (H1-H3), the artifact-pointer checker and its controls (H4-H9: "must live in the ticket folder that re-issued it" vs "must live under `charts/wekan/rules/`"; the `prevgen`/`stale` defect fixtures name different superseded generations), ok messages (H10-H11, H13, H18, H21), engine↔skill equality (H12), the provision-skill CURRENT-pointer arm + its stale-pointer control (H14-H15), t7 artifact parse (H16-H17: main asserts `run[-1] == "Single Session"` and `HITL == run[1:]`; branch asserts `len(run) == 12`, `run[-1] == "Human in the Loop"` and HITL ≠ Lifecycle), t8 engine↔artifact (H19-H20: main imports the module and reads the derived alias; branch AST-walks both literals) | test-needle (placement + vocabulary + posture) |
| 15 | `tests/wekan-board-provision/backfill.sh` | 2 | Harness guard message ("not the 12-name generation — re-run after cf-178 C02's engine flip" vs "not the 12-item Lifecycle generation — re-run after C01 lands") and the b2 legacy-insert message wording | test-needle (vocabulary, cosmetic text only) |
| 16 | `tests/wekan-board-provision/fixtures/ai-dev-schema2-matching.json` | 1 | The conflict is only the `provenance` narrative; the **payload merged silently to main** (§3.3) | vocabulary-shared (fixture) |
| 17 | `tests/wekan-board-provision/fixtures/ai-dev-schema2-labelcase.json` | 1 | same | vocabulary-shared (fixture) |
| 18 | `tests/wekan-board-provision/fixtures/ai-dev-schema2-no-parallel-label.json` | 1 | same | vocabulary-shared (fixture) |

### 3.2 Both sides touched, auto-merged CLEANLY (no conflict — verify, don't assume)

| file | what landed |
|---|---|
| `.rulesync/subagents/agent-board-coord-pr.md` + `.opencode/agents/…` | Union by construction: main's `curl *https://git.spencerslab.com/api/v1/repos/…` + `git credential fill*` rows (verified at merged lines 140/143) and the branch's `resource: charts/wekan/rules/**` allow (merged line 473) |
| `.rulesync/subagents/agent-card-reconcile.md` + `.opencode/agents/…` | Same union: the cf-196 grant lands AFTER the `edit '*' deny` catch-all (merged lines 88-95), the cf-196 D18 last-match-wins position |
| `tests/card-reconcile/surface.sh` | branch's new grant-verdict arms (`edit_verdict("charts/wekan/rules/board-rules-v12.99-kickoff-merge.json") != "allow"`) + main's 17-line change, disjoint regions |
| `tests/coord-inwork/surface.sh` | main's cf-178 C04 `kickoff.session_model` / `resolved_models` template teeth + branch's 6-line grant re-pin |
| `tests/kickoff-branch/surface.sh` | main's m7 re-pin (the mint bullet must name `Kickoff (rename + worktree)` and must NOT name the standalone `Worktree Creation`) + branch's 41-line grant re-pin. Vocabulary-neutral: the merged kickoff name is common ground |

Arm counts are **equal on both sides** for every conflicted suite (measured:
cf96-lifecycle 7/7, checklist-cutover 11/11, backfill 8/8, wekan-board-provision surface 16/16,
rulesync-surface 27/27, agents-md 15/15, gate 24/24, agent-narratives 12/12, kickoff-branch 8/8,
coord-inwork 10/10, session-origin 8/8, card-reconcile 6/6). So a mis-resolution does **not** show
as a dropped ok-count — it shows as a **red inside an existing arm**. Measured branch counts, run
in this worktree today (`PATH=$HOME/.local/bin:$PATH bash tests/…`): 16 / 11 / 8 / 4 / 7 / 6 / 7 /
9 / 7 / 12 / 23 / 14 ok, and `rulesync-surface` exits 1 at **c19** — a pre-existing red recorded in
STATE.json (`pre-existing red set ONLY c19/c24/a11/a17/cf96-deploy t3`); main re-pinned c19 to the
cf-85+D20 two-field roster, so whichever c19 lands decides whether that red survives.

### 3.3 The SILENT-ADOPTION hazard (main's shape lands with no conflict marker)

Verified by reading the merge-tree blobs (`git show 0b81147…:<path>`), not inferred:

| place | what a plain merge lands | why |
|---|---|---|
| `scripts/provision-board.py` `LIFECYCLE_ITEMS` | **main's 12 names, research pair included** | the two leading-name replacements are identical on both sides; main's two inserts and two deletes sit in regions the branch never edited → insert/delete win silently |
| `scripts/provision-board.py` `CHECKLIST_SPEC["Model(s)"]["checked"]` | `[]` (main) | branch never touched that line since base — main's edit lands |
| the 3 schema-2 fixtures' `checklist_extras` | **main's payloads**: Lifecycle 12 w/ research pair, HITL 11, `Model(s).checked: []` | same mechanism; only the `provenance` string conflicted |
| boards Stage map | main's `Pre Plan Research` + `Post Plan Research` rows **added**, `Follow-up cards created` + `Human in the Loop` rows **deleted** → merged file has 19 `| \`…\`` lines vs 18 on either side | rows are separate lines; the branch never edited them |
| boards "Two members never enter the default stage list" | main's "**Four members** …" paragraph | branch line deleted, main line rewritten in place |
| boards Transition / Research-only / Follow-up-cards / friction-card prose | main's (incl. "Since the 2026-12-06 vocabulary ruling dropped `Follow-up cards created`…", which is FALSE under the branch generation) | disjoint edits |
| `pipeline-kickoff`, `pipeline-role-coord` | main's consumer sweep (both now name `Kickoff (rename + worktree)`; role-coord gained one `Pre Plan Research` mention) | branch never touched them; the merged-kickoff name is common ground, the research-pair mention is not |
| `skills/wekan-board-provision/references/checklist-backfill-runbook.md` | main's, naming the research pair | branch never touched it |
| `skills/wekan-board-provision/SKILL.md` capture clause | **branch's** "the ENABLED rule wins the capture" survives in either resolution (main never touched those lines) | disjoint edits |
| `tests/wekan-board-provision/surface.sh` | **main's version wholesale**, incl. the re-pinned **t9** that FAILS the provision skill for stating a Model(s) default check (`if re.search(r"Qwen Dense[^\n]{0,40}default[- ]check") or "Default selection: \`Qwen Dense\`" in text: fail …`) | branch never touched the file |
| `tests/cf178-vocabulary/surface.sh` (main-only, 12 ok) | lands whole; **V4 rejects the `charts/wekan/rules/` placement**, V1/V5/V6/V8/V9 reject the 12/9 vocabulary, V3 rejects the branch artifact's single `checkItem` | branch has no counterpart file to conflict with |

---

## 4. What each resolution option mechanically preserves / reverts

### 4.1 Option A — the branch (kickoff-merge) vocabulary wins

Overridden `origin/main` content (the parts that must lose):

| surface | main text that is discarded |
|---|---|
| `provision-board.py` | the `LIFECYCLE_ITEMS` literal (hand-edit back to the branch's 12 — **it does not conflict**, so the resolver must remember to); `HITL_ITEMS = LIFECYCLE_ITEMS[1:]` → the literal 9; `CHECKLIST_SPEC["Model(s)"]["checked"] = []` → `["Qwen Dense"]`; the vocabulary comment block; `RULES_ARTIFACT` → `charts/wekan/rules/board-rules-v12.99-kickoff-merge.json` (+ main's append-only comment sentence, which is true and worth keeping in the comment) |
| boards skill ×2 | hunk 1's Model(s)/Lifecycle/HITL bullets, hunk 2's row wording, hunk 3's default paragraph, hunk 4's Transition+cutover — **plus** the silent regions: delete the two research Stage rows, re-add the `Follow-up cards created` + `Human in the Loop` rows, restore the "Two members …" paragraph, re-word the Follow-up-cards trigger section (main's version asserts the stage was dropped), re-word the Research-only trigger sentence, revert the `Pre Research` → `Pre Plan Research` rename in the legacy-HITL mapping |
| `overview.md` + `AGENTS.md` | the "eight default stage names, the same nine legs" wording → the "nine stages" wording |
| provision skill | hunks 1-3 (description, spec paragraph, import section) — keep main's append-only warning sentence inside the branch's text; the branch's ENABLED-capture clause already survives |
| 3 fixtures | payloads back to Lifecycle 12 / HITL 9 / `Model(s).checked: ["Qwen Dense"]` + the branch's `provenance` |
| tests | `cf96-lifecycle` (all 16), `checklist-cutover` (all 21), `backfill` (2 messages), `rulesync-surface` c11 windows + c18 `stage_rows` list & row-count law, `agents-md` c9 — **plus `tests/wekan-board-provision/surface.sh` t9 and `tests/cf178-vocabulary/surface.sh` V1/V3/V4/V5/V6/V8/V9**, neither of which conflicts, so neither shows up in a conflict list |
| runbook / role-coord | the `Pre Plan Research` mentions in `skills/wekan-board-provision/references/checklist-backfill-runbook.md` and `.rulesync/skills/pipeline-role-coord/SKILL.md` |

What **survives** of AD-178 under option A (i.e. it is not collateral):

- The **Creation law** section (never hand-create a standard checklist / never tick what the human
  didn't ask) and its citations in the follow-up-card + friction-card sections — non-vocabulary.
- The whole **reconcile tuning**: `pipeline_cap` control-card law, `PIPELINE_CAP_DEFAULT = 1`,
  clamp 1-10, fail-open `Pipelines` pickup filter (Card pickup step 4b), running-set/spend order,
  stickiness, re-read law, the **current-model duty**, the session-API **shell-spellings** law,
  the typed-board-reads paragraph, the always-link PR sentence.
- The **model-route** generation (`route:*` aliases, inherit-on-blank, D35c) in `pipeline-models`,
  `pipeline-kickoff`, `boards` — note `rulesync-surface` hunk 3's needles are **forced to main's
  side** here, because main's alias prose merged silently into the boards routing paragraph;
  keeping the branch's id-literal needles would redden c11 against text the branch never edited.
- The **PR-transport** rows (`curl` pinned to the repo API + `git credential fill`) and
  `pipeline-push-pr` contract; the `.rulesync/subagents/*` union auto-merged.
- `.agents/loops/*` retirement rows, the `cf178-*` suites except `cf178-vocabulary`'s vocabulary
  arms (`cf178-checklist-law` 7 ok, `cf178-reconcile` 15 ok, `cf178-loops` 6 ok, `cf178-hop` 16 ok,
  `cf178-pr-lane` 31 ok, `cf178-model-routes` 12 ok all ride vocabulary-free).
- `fe2b7fec7` (retire GitHub Actions → `.forgejo/workflows/{rulesync,aislop}.yaml`,
  `.github_old/`, `.rulesync/rules/00-comments-and-slop.md`) rides entirely; its only interaction
  with cf-196 is the admit-list hunks (#9, #10 above), resolved as a union.
- cf-156's Actual-Budget MCP block in `.opencode/opencode.jsonc`, the litellm/gpu/monitoring
  changes, and all release bumps — disjoint.
- cf-178's artifact file itself stays in the tree (nothing deletes it), but becomes an **unapplied
  orphan**: the engine pointer no longer names it, and `cf178-vocabulary` V4 (which *requires* the
  pointer to live in that folder) must be re-cut or the suite retired.

Cost: ~10 non-conflicting surfaces (§3.3) must be hand-fixed on top of the 76 hunks, or the
merged tree is red in suites that never conflicted.

### 4.2 Option B — main (research-rounds) wins

Re-cut / reverted on the branch side:

- **Artifact**: content (Lifecycle 12 research pair, HITL 11, `checkItem` removed), **name**
  (`board-rules-v12.99-kickoff-merge.json` → superseded by `board-rules-v12.99-research-rounds.json`)
  and **home**: `charts/wekan/rules/` + its `README.md` become unreferenced (cf-196 D11/D12/D13
  undone), and the cf-196 C02 grant (`edit charts/wekan/rules/**` on five board-family agents, the
  five `.rulesync/subagents/*.md` rows + matrix cells + six re-pinned suites) keeps a real file
  grant over a path nothing points at.
- **Engine constants**: the branch's literal 9-name `HITL_ITEMS` → derived slice; `Model(s)
  .checked` → `[]`; the vocabulary comment; `RULES_ARTIFACT`.
- **Skills**: boards (both), provision skill (both its vocabulary hunks and the count wording),
  `overview.md`/`AGENTS.md`.
- **Test suites**: the branch's re-cuts revert — `cf96-lifecycle` (16), `checklist-cutover` (21),
  `backfill` (2), `rulesync-surface` c11/c18, `agents-md` c9, the 3 fixtures, and `backfill.sh`'s
  harness message. Ok-counts do not drop (arm counts match per §3.2) — the branch's arms simply
  become main's. The branch-only `tests/wekan-board-provision/lane-inert.sh` (4 ok) and
  `tests/session-origin/surface.sh` additions ride untouched; `agent-narratives` N7 still needs the
  union (the branch's `agent-board` single-grant checker must survive alongside main's ruling-17
  carve, or `agent-board`'s grant reddens N7).
- **Live-board consequence, measured here rather than argued**: running main's engine against a
  schema-2 snapshot whose extras equal the live ENABLED rule emits

  ```json
  {"action": "update_createcard_checklists",
   "artifact": ".agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/board-rules-v12.99-research-rounds.json",
   "drift": [
     "Human in the Loop: items ['Exploration', 'Agent Decides Research', 'Planning', 'Test Writing', 'Chunk Development', 'Chunk Review', 'Final Review', 'Deployment', 'Single Session'] want ['Exploration', 'Agent Decides Research', 'Pre Plan Research', 'Planning', 'Post Plan Research', 'Test Writing', 'Chunk Development', 'Chunk Review', 'Final Review', 'Deployment', 'Single Session']",
     "Lifecycle: items ['Kickoff (rename + worktree)', 'Exploration', 'Agent Decides Research', 'Planning', 'Test Writing', 'Chunk Development', 'Chunk Review', 'Final Review', 'Deployment', 'Single Session', 'Follow-up cards created', 'Human in the Loop'] want ['Kickoff (rename + worktree)', 'Exploration', 'Agent Decides Research', 'Pre Plan Research', 'Planning', 'Post Plan Research', 'Test Writing', 'Chunk Development', 'Chunk Review', 'Final Review', 'Deployment', 'Single Session']",
     "Model(s): checked ['Qwen Dense'] want []"]}
  ```

  i.e. **three named drift legs** (Lifecycle, HITL, Model(s) checked). The same run against the
  branch engine returns no `update_createcard_checklists` at all — only the two designed
  `create_list` ensures (`Awaiting Answers`, `Timeout`), which is the suites' "zero checklist
  actions" pass shape (checklist-cutover t3).
  Under B the owner therefore **owes a board import** (backup → clear the enabled rule's extras →
  Import JSON of the research-rounds artifact → re-capture → dry-run `[]`), plus the `Repo:`/
  list-title `CurateForest.com` item stays open as before. The mismatch is invisible to CI: main's
  suites pin main's engine against main's fixtures, so only an owner-collected snapshot reveals it.
- Also under B: cf-196's D8 promise in the plan ("a re-collected schema-2 snapshot … must report
  ZERO actions with no further owner import") becomes false, and the boards cutover step (4)
  sentence about the enabled rule ("no re-import is owed") is the branch text that must go.

### 4.3 Per-file side to take, if the owner rules "branch vocabulary wins" (a working sheet)

| file | side |
|---|---|
| `provision-board.py` | branch for H1/H2/H3, **plus** a hand-edit of the silently-merged `LIFECYCLE_ITEMS` and `Model(s).checked`; keep main's append-only sentence in the artifact comment |
| `boards/SKILL.md` (src; regenerate the mirror) | branch for H1/H3/H4, either side for H2 (both merged the Kickoff row — main's wording is a hair richer; take branch to keep the D14 citation), **plus** the six silent-region fixes in §4.1 |
| `overview.md` (→ `AGENTS.md`) | branch |
| `wekan-board-provision/SKILL.md` | branch for all 3, keeping main's append-only warning inside H3's text; keep the branch's ENABLED-capture clause (already in) |
| `agents-sync/references/permissions.md` | **union**: main's `coord-pr` PR-transport sentences + branch's five cf-196 grant cells |
| `agents-md.sh` | H1-H4 **union** of admit paths; H5-H6 branch |
| `gate.sh` | H1-H2 **union** of admit paths |
| `rulesync-surface.sh` | H1 union; H2/H4-H7 branch; **H3 main** (its model-route needles are forced by main's silently-merged alias prose) |
| `agent-narratives/surface.sh` | **union** of the two N7 re-arms (main's R17 carve + branch's `boardgrant.py`), otherwise either main's SDLC model-row deletions or the branch's `agent-board` grant reddens N7 |
| `cf96-lifecycle/surface.sh`, `checklist-cutover.sh`, `backfill.sh`, 3 fixtures | branch, **plus** the silent fixture payloads and `Model(s).checked` |
| `tests/wekan-board-provision/surface.sh` (no conflict) | re-cut main's t9 to the branch posture |
| `tests/cf178-vocabulary/surface.sh` (no conflict) | re-cut V1/V3/V4/V5/V6/V8/V9 to the ruled generation, or retire the suite with a note in `FRICTION.md` |
| everything else (loops, pipeline-* skills, `cf178-*` siblings, `.forgejo`, litellm, bumps) | main, untouched |

---

## 5. RECOMMENDATION (evidence, not pressure)

The evidence lines up on one side of the vocabulary question and one side of everything else:

- **Live truth (re-read today, read-only):** the enabled createCard rule
  `KXjnRdcYeYMyrHa6q` equals the **branch artifact byte-for-byte on all five checklist strings and
  on its single `checkItem`**, and its title equals the branch artifact's internal title (the exact
  parity cf-196 D13 was written to preserve). Nothing on the board carries `Pre Plan Research`,
  `Post Plan Research`, or a zero-`checkItem` posture; the rule set is unchanged since the
  2026-12-09 EXPLORE read, so AD-178's import leg was never run (its own PR body: "No chunk wrote
  to the board"; the import is a listed USER-owned leg).
- **Owner rulings, by date:** cf-196's batched round (2026-12-09, D11-D16) rules the artifact
  home (`charts/wekan/rules/`), the pin-honest rename, the merged `Kickoff` Stage row with the
  **nine-stage blank default kept**, the scoped grant, and Q3's "only re-cut what your own diff
  breaks". AD-178's rulings 2 and 3 (2026-12-06) rule the research pair and the two drops. Neither
  set names the other; the two generations are genuinely rival owner rulings, and only the owner
  can say which one stands. The live board, the later ruling date, and cf-196's stated
  no-re-import-owed contract all sit on the branch side; AD-178's two reversals sit on main's.
- **Mechanics of least harm:** the branch's vocabulary matches the thing the engine actually
  measures (§4.2's two dry-runs: zero drift vs three named drift legs), and option B additionally
  strands cf-196's whole deliverable (tracked artifact home + README + the five-agent file grant)
  over a path nothing points at. Option A keeps 100 % of AD-178's non-vocabulary work, but it is
  **not** the default outcome of a plain merge (§3.3) and it must re-cut two suites that never
  conflicted (`wekan-board-provision/surface.sh` t9, `cf178-vocabulary`), or the landed tree is red.

Read plainly: **Option A (branch vocabulary + placement wins, AD-178's non-vocabulary tuning
rides)** is the resolution consistent with the verified live board and with the owner's later
cf-196 Q1-Q5 rulings — provided the resolver treats §3.3 and §4.3 as part of the work, and
provided the owner explicitly retracts or re-defers AD-178 rulings 2 and 3 so the record says who
chose it. **Option B is coherent only together with an owner board import** of
`board-rules-v12.99-research-rounds.json` (backup first, extras cleared) and a re-cut of cf-196's
artifact/grant home; without that import it lands a repo that its own engine reports as drifting
from production.

---

## 6. Everything else `origin/main` changed in this neighborhood beyond the vocabulary

| change | rides |
|---|---|
| `8992d3953` AD-178 C01/C06/C07: `Creation` law, cap + `Pipelines` filter, stickiness, current-model duty, shell-spellings law, typed board reads — in `.rulesync/skills/boards/SKILL.md` (+mirror), `.agents/loops/card-reconcile.md`, `.agents/loops/pipeline-worker.md` | yes, all non-conflicting |
| AD-178 C03/C04/C05: `peers.radiance` retired, `pipeline-models` alias routes + D35c inherit-on-blank, `pipeline-kickoff`/`pipeline-role-coord`/`pipeline-models`/`pipeline-push-pr`/`pipeline-role-deploy`/`pipeline-conventions` edits, the `.rulesync/subagents/*` PR-transport rows | yes (and `rulesync-surface` c11 hunk 3 must take main's side, §4.3) |
| AD-178 C08: 7 new suites `tests/cf178-{checklist-law,hop,loops,model-routes,pr-lane,reconcile,vocabulary}`, `VERIFY-pr-lane.md`, 5 card payloads, `CONTROL-CARD-pipeline-cap.md` | yes — only `cf178-vocabulary` fights the branch generation (V4 placement hardest) |
| `fe2b7fec7` retire-github-actions: `.github/` → `.github_old/`, new `.forgejo/workflows/{rulesync,aislop}.yaml`, `.rulesync/rules/00-comments-and-slop.md`, `AGENTS.md`/`overview.md` CI lines, `tests/opencode/aislop-pin-parity.test.ts`, several `tests/services/forgejo-*` re-pins | yes; its only clash with cf-196 is the shared **admit-list lines** in `agents-md.sh` / `gate.sh` / `rulesync-surface.sh` |
| `571a83a88` + `8294999fa` cf-156: Actual-Budget MCP blocks in `.opencode/opencode.jsonc` (`oauth: false` disarm) | yes, disjoint from everything here |
| `skills/wekan-api/SKILL.md`, `skills/wekan-mcp/SKILL.md`, `references/{call-shapes,wekan-mcp-ops}.md`, `tests/wekan-mcp/board-context.sh`, `tests/boards-deps/surface.sh`, `tests/wekan-board-provision/surface.sh` | yes — the last one is the §3.3 trap |
| `b982b7a09` fanout byte-lock re-pin, `e311aeadf`/`3ade65a78` fan-out passes, radiance/llama-swap/litellm work, ~80 `chore(release)` bumps | yes, disjoint |

---

## 7. Commands the landing session should run (read-only evidence for the ruling)

```bash
# 1. conflict shape (read-only; writes objects only)
git merge-tree --write-tree origin/main HEAD | head -1
git status # after any real merge attempt in a scratch worktree — the landing is owner-owned

# 2. live truth, re-read (dev-boards, read-only)
#    get_rule(TNQJ2BrXenZovngTS, KXjnRdcYeYMyrHa6q) → enabled, 1 checkItem, 12/9, CuratedForest.com
#    list_rules(TNQJ2BrXenZovngTS) → 24 rules, 5 “Std checklists + defaults”

# 3. drift both ways (this run used copies in /tmp/opencode/gen/)
python3 scripts/provision-board.py --fixture <schema-2 snapshot of the ENABLED rule> --dry-run --format json   # branch: no update_createcard_checklists
python3 /tmp/.../provision-main.py  --fixture <same snapshot>                    --dry-run --format json       # main: 3 drift legs

# 4. suites that must be green after the resolution
export PATH=$HOME/.local/bin:$PATH
bash tests/wekan-board-provision/surface.sh            # 16 ok (t9 posture is the one to watch)
bash tests/wekan-board-provision/checklist-cutover.sh  # 11 ok
bash tests/wekan-board-provision/backfill.sh           #  8 ok
bash tests/wekan-board-provision/lane-inert.sh         #  4 ok (branch-only)
bash tests/cf96-lifecycle/surface.sh                   #  7 ok
bash tests/cf178-vocabulary/surface.sh                 # 12 ok on main — re-cut/retire under Option A
bash tests/agent-board-coord/{rulesync-surface,agents-md,gate}.sh   # 27/15/24 arms; c19 pre-existing red on the branch
bash tests/agent-narratives/surface.sh tests/card-reconcile/surface.sh  # N7 union must be checked by hand
rulesync generate --check
```

RESULT block follows in the hand-back message.
