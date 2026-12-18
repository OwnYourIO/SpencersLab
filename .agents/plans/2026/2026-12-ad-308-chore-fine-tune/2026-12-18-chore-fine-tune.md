# PLAN: AD-308 Fine Tune — update-processing card defaults, Async unset-Interactive, reconcile Provider-Local assumption
feature: 2026/2026-12-ad-308-chore-fine-tune
card: `CARD.yaml` — BOARD RUNS ONLY (coordinator-written at kickoff; not yet present at plan time — see the wekan-mcp skill's CARD.yaml section, cited).

## Goal
Land the owner's three 2026-12-18 directives into doctrine: (1) cards created for update processing carry `Interactive = None` + `Difficulty = Easy` at creation, (2) an unset `Interactive` field resolves to `Async` instead of `Real Time`, and (3) the reconciler assumes `Provider: Local` for unlabeled cards unless a `Provider:` label or a specific ask/answer says otherwise. Primary surface: `.rulesync/skills/boards/SKILL.md` + three small companion sources, then `rulesync generate` with sources and generated mirrors in one commit.

## Out of scope
- No live-board mutation of any kind: no dropdown/label/checklist change on existing cards (AD-308's own `Interactive`/`Difficulty` values are owner-set), no rules import, no control-card writes.
- No `scripts/provision-board.py` change — directive 2 changes the unset READ, never the option roster; option order/ids are index-keyed (insertions invalidate stored answers).
- No `.agents/loops/**` change — body edits rotate the approved loopFingerprint (owner-owned); the retired `.agents/loops/pipeline-worker.md` copy of the old unlabeled ask stays byte-frozen (pinned history, `tests/provider-loops` `$API`).
- No `charts/wekan/rules/**` change — createCard rule artifacts carry no custom-field route; the stamp is agent-side `set_card_custom_field`.
- No permission-block change beyond **C02**, the owner-instructed catch-up merge-tail extension (owner instruction 2026-12-18, DECISIONS Deferred — executed IN THIS SESSION, superseding the watcher's own-branch advice; AD-311 stays in Inbox as the durable record of the ask). `agent-dependency-manager` still keeps its board-write-free surface (Open question Q2).
- No plugin-lane change — `.opencode/plugin/**` carries none of these defaults (EXPLORE grep).
- The pre-existing `tests/cf178-reconcile` K10 vacuous control: repaired by the Test Writing session as a mechanical test-suite fix (decision D-C10), not a dev chunk and not expected-red.

## Commands
All suites run from the repo root. Green after the chunk lands; agent-test sees its own new pins designed-red before dev.

- test (surface suites pinning the edited prose):
  `bash tests/ad308-fine-tune/surface.sh` (NEW — the AD-308 directive pins, C01 Tests) ·
  `bash tests/cf96-coord/surface.sh` (t9/t10: three-mode set, unset-window, the `unset…(mutates|writes back|stamps|sets the field)` ban over boards + pipeline-role-coord) ·
  `bash tests/ad-273/surface.sh` (t9: ladder-WHETHER/mode-CHANNEL precedence window + `No mode cancels a pipeline gate`, source AND mirror) ·
  `bash tests/ad296-questions/surface.sh` (Q2: five citers, zero second copies of the channel table) ·
  `bash tests/provider-loops/surface.sh` (t5/t11: Provider filtering anchors, `unlabeled…(ask|kickoff)` window, the `ask-on-unlabeled` literal) ·
  `env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/rulesync-surface.sh` (c21 provider windows + banned strays; c28 Post-plan write-back census) ·
  `env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/agents-md.sh` (c11: the AGENTS.md Provider sentence keeps its `unlabeled-card ask)` tail) ·
  `bash tests/cf178-reconcile/surface.sh` (K10: conflict-watch pins + the repaired control biting)
- test (C02 permission surface — the owner-instructed merge-tail chunk):
  `bash tests/ad308-fine-tune/surface.sh` (t6 arm: the two tail rows ×5 sources + mirrors, floor neighborhood) ·
  `bash tests/agent-perms/surface.sh` (GIT_SHARED tail-row list + verdict fixtures + census; A25 floor byte-identity must stay green UNTOUCHED; `CHUNK_BASE` defaults to HEAD there) ·
  `bash tests/agent-deploy/surface.sh` (t2 verdicts + documented-delta tuple) ·
  `bash tests/cf178-pr-lane/surface.sh` (P3 deploy↔dev-pr parity modulo the extended delta filter, src+mirror)
- generation: `rulesync generate` after source edits; run it a SECOND time (must be a no-op); `rulesync generate --check` exits clean. Never `rulesync gitignore`.
- scoping: `git status --porcelain` — only the C01/C02 Files-in-scope paths, their generated mirrors (`.opencode/skills/**`, `.opencode/agents/**` for the touched sources), `tests/ad308-fine-tune/`, `tests/cf178-reconcile/surface.sh`, `tests/agent-perms/`, `tests/agent-deploy/`, `tests/cf178-pr-lane/`, and this ticket folder may appear.
- quality: `npx aislop scan --changes --json` — no error-severity findings on touched files (CI runs `aislop ci --changes` on the PR).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | All three directives into boards + companions, regenerate, one commit | M | 1 | [] | — |
| C02 | Catch-up merge tail extended to the origin/main base shape (×5 sources, owner instruction 2026-12-18) | M | 1 | [] | none — minted post-C01 under the owner's in-session instruction; C01 is done, and C02 shares no source file with C01's payload (permission blocks vs boards doctrine); its t6 arm merely extends the ad308-fine-tune suite C01's test session authored |

Two chunks. C01: every directive edit sits in `.rulesync/skills/boards/SKILL.md` or a companion that regenerates in the same `rulesync generate` pass, and the pin families read source+mirror parity (ad-273 t9, c21/c28 twins) — splitting would leave the repo's own validation gate red between commits. C02: the five permission sources + matrix row + test re-pins land in one commit by the same law (Twin law + the P3/t2 cross-suite agreement arm).

## Wave order
1. C01 (alone). The Test Writing session precedes it in the same wave: it authors `tests/ad308-fine-tune/surface.sh` (designed red), repairs the K10 control, commits/pushes, and opens the run's first PR.
2. C02 (owner-instructed follow-up, same branch/PR, minted after C01 landed). Its Test Writing follow-up session precedes the dev leg: authors the t6 arm (designed red) + re-pins `agent-perms`/`agent-deploy`/`cf178-pr-lane`, commits/pushes riding the run's PR; then C02 dev → review. C02 depends on nothing pending — C01 is done; the two chunks are otherwise independent concerns on one branch (accepted here by owner instruction, which overrides the one-branch-one-concern routing the watcher proposed).

## Risks / assumptions
- **Base currency.** EXPLORE measured `origin/main` = `34c9d3f4e` ≠ this worktree's base `f1be4340f`. Coord rebases the branch onto current `origin/main` before Test Writing and re-runs the Commands; every line number in EXPLORE.md and this plan is at `f1be4340f` — later agents locate prose by QUOTED TEXT, never by line.
- **Two live word-traps.** (a) cf96 t10's ban regex `unset[^.]{0,60}(mutates|writes back|stamps|sets the field)` runs over the boards and pipeline-role-coord sources — every new stamp sentence must stay clear of `unset` within 60 chars of those verbs (the C01 recommended literals do). (b) rulesync-surface c28 bans the `set_card_custom_field` + `Difficulty|Effort:|Interactive|Max sessions|Provider` pairing INSIDE `## Post-plan card write-back` — the stamp legs land in Board facts / the sweep / Follow-up cards, outside that awk window.
- **The boards file is the repo's most-pinned prose.** The Commands list is the known pin set (EXPLORE's verification map); if review finds any OTHER suite red after the edit, it attributes by re-running at base (a suite red at `f1be4340f` and still red = pre-existing; newly red = this change).
- **Directive 2 wording drift hazard.** "`Real Time` is today's shape" (L485) reads as the default; after the flip it must read as one mode's description. The three mode descriptions keep their consequence words (`notify`/`surfaces`, `pr`/`collected`, `continue`/`best guess`) — cf96 t9's teeth reddens a None-into-Async collapse.
- **c21 banned strays.** New provider prose must not contain `claimable by both`, `whichever claims first`, `either may take` (superseded batched-round shapes).
- **Assumption:** the stamp verb for a created card is `set_card_custom_field` with the OPTION ID resolved live by name (`list_custom_fields`/`get_custom_field`) — no `cf259…` literal enters doctrine prose (the F3 law; boards echoes it).

## Open questions
- **Q1 (plan, directive-1 scope).** Do friction-follow-up Inbox cards and plain non-update follow-up cards also carry the `Interactive = None` + `Difficulty = Easy` stamp? — best guess taken: **No** — the card text scopes the stamp to update processing ("renovate/dependency-update cards, update follow-ups"); friction records and ordinary follow-ups keep blank dropdowns (a blank field is an answer). — impact: if the owner wants EVERY agent-created card stamped, widening the Creation-law sentence is a one-line follow-up.
- **Q2 (plan, directive-1 machinery).** `agent-dependency-manager` has no `dev-boards` grant today (EXPLORE grep) — should it gain board-write so it can mint/stamp cards itself? — best guess taken: **No permission change** — the directive's dependency-manager half is prospective; the stamp doctrine covers update-processing cards whichever named lane's creation path mints them, and today that path is the reconciler's sweep plus board-family follow-ups. — impact: the dependency-lane line stays a cite until the owner grants the surface; a grant would be an owner-gated permission-block change (agents-sync audit).
- **Q3 (plan, directive-2 surface).** Should `.rulesync/rules/overview.md`/`AGENTS.md` name the new Async default (it says only "the `Interactive` field is question handling")? — best guess taken: **No** — AGENTS.md never named the old default either; the boards interactive bullet stays the unset default's single home. — impact: AGENTS.md stays default-silent; doctrine readers resolve the default through /boards.
- **Q4 (plan, directive-2 brief leg).** Should the reconciler's spawn brief also state the `Interactive` mode the spawned run resolves to (for an unset field, `Async` under directive 2)? — best guess taken: **Yes** — one dated clause appended to the spawn contract's pre-resolved-answers sentence; the brief is already the consumption point for pre-resolved answers and this costs no card mutation. — impact: deterministic mode for scheduled runs without a card read guess; if the owner declines, one clause comes back out.
- **Q5 (plan, directive-3 ask trigger).** What counts as "a specific ask/answer says otherwise" that still fires the provider question on a reconciler spawn? — best guess taken: **a card text, comment, owner answer, or the run's launch that explicitly names a provider (or contradicts Local, e.g. the Q13 `Difficulty: Large` report path)** — never a blank Model(s) checklist or a blank provider-shaped field, which stay answers, not gaps. — impact: defines when the relaxed ask fires; the C01 wording carries the examples.
