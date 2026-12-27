---
name: boards-kickoff
description: "Card-driven kickoff, research-only, grouped-sibling, variant-run, post-plan write-back, follow-up and friction cards for board runs. MUST-loaded by agent-coord; never auto-selected."
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Boards — kickoff

Load `boards` first, then this subskill. This file owns kickoff: the card answers that replace live kickoff questions, plus the write-back, follow-up, grouped-sibling, variant-run and friction-card flows.

## Card-driven kickoff — replaces agents-kickoff Q1–Q2 for board runs

For card-driven runs this section REPLACES the live `agents-kickoff` questions (type, models, slug) and feeds `agents-models` routing from the card instead of a live question. `agents-kickoff` and `agents-models` stay byte-identical and authoritative for the plain coord variants; the override lives here, not in their files (D1).

Checked checklist items and set custom fields ARE the user's answers: consume them, do not re-ask what the card answers; only genuine gaps join the batched round.

Before consuming the five standard checklist answers, read `charts/wekan/rules/AGENT-CONTEXT.md` — the canonical board-rules generation and the live-board lag it records, so a stale-looking checklist vocabulary reads as the known generation lag, not as drift (AD-184).

**Ask when unclear** — when it is not clear which `Services`, `Type`, `Lifecycle` or `Human in the Loop` items apply to the card a run is creating or writing back to, the run ASKS rather than guessing silently, through the lane's channel (the question-channel table in `agents` — cite, never restate) and recorded in `QUESTIONS.md`. A blank checklist is still an answer (the Blank-defaults law): this duty is about a run that must CHOOSE items, and it never cancels that law. Where the question is which HITL items apply to a LARGE plan, the ruled test is the blast radius — four or more containers/charts/services — not the chunk count (Q13). Where the human's ask is research that sets the project's direction, the candidate HITL wording includes the `Research` stop (AD-309 C02 item 4) — direction-setting research is a stop point, so the wording offers `Research` beside the default pair and says why.

- **type** — the checked Type item; none checked → the question joins the
  batched round.
- **models** — the routing chain, read once per role and reported in the
  RESULT: the dropdowns when populated win first — `Model Map` plus the nine
  cells `Model: coord`, `Model: explore`, `Model: research`, `Model: plan`, `Model: test`, `Model: code`, `Model: review-chunk`, `Model: review-full`, `Model: deploy`, each stored option id resolved back to its label
  through `get_custom_field` (never a hardcoded id: the create path stores the
  caller's ids verbatim) — else the checked Model(s) items exactly as today,
  else no name at all and the run inherits. Which field value resolves to which
  alias is `agents-models`' Board routing dropdowns section — cited there,
  never restated here — and `Skip` in a `Model` cell routes nothing: it takes
  that role's stage out (owner ruling D22; the Stage map is the single stage
  authority).
  Model(s) fallback, unchanged and live through the transition (D14): if NO item
  is checked (a card created outside the
  multi-action rule's reach), the answer is **inherit — pass no `model`**
  and let the provider config's peer priority pick the lane, per the
  `agents-models` blank-Model(s) rule (D35c) — WITHOUT mutating the card.
  Then: exactly one checked →
  that model for every tier; several checked →
  the largest drives planning (plan / research / final review), the smallest
  drives code (test / dev / chunk review). The combos are routes, not
  options, and they resolve through the `agents-models` Kickoff picker mapping
  — cite it, never restate its ids: `Qwen Flash` + `Local` checked together →
  the combination rule's served fleet-default long-context lane (other quants
  only on explicit request, per `agents-models`); `Qwen Dense` + `Local` →
  the q27 lane on explicit raw-trio request only, unless another quant is
  explicitly requested (owner ruling 2026-11-22, D20; the aliases retired
  2026-12-13, D-P34); only **Local** checked →
  **inherit** — pass no `model` for every role. Transition alias (temporary): a
  live card whose Model(s) checklist still names the dense item `Qwen 27b`
  is consumed as `Qwen Dense`, while a card carrying `Qwen Flash` keeps its
  meaning; the alias exists only until the owner renames the live checklist
  (the `boards-lifecycle` Board-side cutover step — USER-owned), retires with that
  rename, and never touches a provider-catalog model id. The size order and the alias
  resolution authority stay in `agents-models` — reference it, never
  duplicate its table. Record the resolved tiers in STATE.json
  `kickoff.models`, with the session-read `kickoff.session_model` +
  `kickoff.resolved_models {route, plan, code, context}` (`agents-kickoff`
  Hand-off), and in the claim comment — never as a custom field. Dated
  cross-check (2026-11-28 cf-160): the `gpu-ai` ids are PROVIDER
  ids, not cluster claims — the endpoint is served by the gpu cluster's
  llama-swap since the fleet moved with the GPU VM; no route id, default
  selection or Model(s) label moves with the cluster (literals are
  owner-gated, cf-143 D27).
- **provider** — the same chain shape, read once (Dated 2026-12-17, AD-296 C04: the provider dropdown FIELD is retired — LABEL-only): the card's `Provider:` label routes exactly as today; else (Dated 2026-12-19, AD-386 C03, owner instruction: the ask-on-unlabeled kickoff question is removed entirely) the run assumes `Provider: Local` (Provider filtering below) — a spawned run consumes the brief's pre-resolved provider, the reconcile brief's consume law, cited above. `Local` routes the local alias lanes, `OpenRouter` the explicit-choice hosted posture; the Q13 Large-outranks-label contradiction path retired with the option in the AD-377 C02 restructure — no `Model Map` option names a hosted endpoint any more. Labels stay human-owned: an agent never creates, mutates or deletes one.
- **priority** — RETIRED with the field (AD-296 Q7, 2026-12-17): the `Priority` NUMBER field is gone and its string→int
   coercion leg retired with it. STATE.json `kickoff.priority {raw, class}` now RECORDS the retirement —
   `raw` always `null`, class `default` unless a `Model Map` or `Model: <role>` dropdown says otherwise
   (the dropdowns inherited the field's serving-class input; `agents-models` owns the class intake). The D20
   write permission it carried (agents MAY set the field on the card this run claims and on cards this run
   creates) is history; every other card and ALL bulk board-data mutation still need explicit owner direction.
- **interactive** — the `Interactive` dropdown is this run's QUESTION-handling
  mode, and it is not the `-interactive` tier word in a `Model` cell: the two
  spellings share no resolution (Q13). `Real Time` is the live-ask shape — the
  `question` surfaces live and `question-notify` pushes it; `Async` collects the
  ask onto the run's PR (`agents-push-pr`'s check-box blocks, cited, never
  restated) and EXPECTS the answer before the step it gates is called done;
  `None` collects it the same way with NO expectation and continues on the
  recorded best guess. An unset field is an answer: `Async` governs, no card
  mutation (owner directive 2026-12-18, AD-308; `Real Time` stays an explicit
  choice). The `agents-role-coord` "Question triage" ladder governs WHETHER a
  question becomes a user question at all; this field governs only the CHANNEL
  (live question+push, PR check-box, or record-and-continue) of a rung-7 ask
  that survives the ladder. No mode cancels a pipeline gate — the plan-approval pause and a
  checked Human in the Loop stop stand whatever the mode, the batched plan round
  is unchanged, the 15-minute Awaiting Answers breach stays the reconciler's
  backstop, and a `question` is never a waiting mechanism. `Async` on a `-local`
  run with no PR uses the card-comment + batched-round channel and SAYS which it
  used; no PR is minted to park a question. STATE.json `kickoff.interactive`
  records the mode.
- **coord** — the `Coord` dropdown selects the spawned `agent-coord`'s mode, not its agent: every spawn is `agent-coord`, and the mode rides the launch brief (`agents-role-coord`'s Coord-mode section owns the push/commit law per mode; cite it, never restate it). Read it by name (`PR` / `Commit-only` / `Dependency`) through `list_custom_fields`/`get_custom_field`, never a hardcoded option id. Cards still carrying a pre-AD-504 value are consumed through the Coord transition read below — its single home — and an unrecognised value stops and reports, never guesses. STATE.json `kickoff.coord` records the resolved mode beside the raw stored value.
- **parallel sessions** — the `Parallel Sessions` dropdown is the ceiling on the subagents
   THIS coordinator launches at once; unset defaults to **4** for FAN-OUT sizing
   (AD-296 brief O — the fan-out law itself is `agents-role-coord` step 4's,
   which also states the writer-overlap split: the prohibition is unchanged, one
   session at a time holds the tracked files, cited never restated). `1` is
   today's serial law, unchanged. Above 1 the coordinator's dependency test
   decides the overlap — `agents-role-coord`'s step 4 carries the law with its
   commit-integrity floor (cited, never restated). Layer law, once: this cap
   bounds SUBAGENTS in one run, the control card's cap bounds COORD
   RUNS board-wide — independent axes, and raising one never raises the other.
   The human-created `Research: Parallel` label drives nothing since cf-259 Q17
   (`Parallel Sessions` subsumed it); the label and its engine ensure stay put
   until the owner's P3 leg deletes them. STATE.json
   `kickoff.parallel_sessions {raw, effective}` records it beside `kickoff.models`.
- **human-in-the-loop** — the checked Human in the Loop items are THIS
  run's stop stages: each checked item stops the run AFTER that step
  completes (even if a later stage is skipped) and waits for human input
  before continuing. A card still carrying the legacy HITL items follows
  the transition mapping (Plan → Planning, PR → Deployment,
  Research → Pre Plan Research). Nothing checked = route from the default
  (the Blank defaults section — `Deployment` always, `Planning` on the
  ruled large-plan test) WITHOUT mutating the card — and the plan-approval
  pause defers to these checks on board runs: it fires only when `Planning` is
  checked here, non-board runs keep the always-on pause (the Stage map's
  `Planning` row).
- **lifecycle** — the checked Lifecycle items are THIS run's stage list;
  what each stage runs is the Stage map's table alone (cite it, never
  restate). Nothing checked = the standard default loop (the Stage map's
  Blank defaults section). A card still carrying the legacy Research
  checklist follows the transition rule instead — its items time research
  only, they never gate stages. The leading stage gates like every
  other name on the checklist: a curated set that omits `Kickoff (rename +
  worktree)` opts the run into that one row's consequences together —
  uncommitted-in-place work with zero commits (D28), no mint and no branch
  requirement, plus the null-session record of D15 — the leg mechanics being
  `agents-kickoff`'s; a card still carrying the two separate leading names
  reads each of them as its own gate, exactly as before. The blank default
  checks the merged stage, so the ordinary run mints and renames exactly as
  the legs describe.
- **Sessions** — the `Sessions` custom field if already set (parsed per Resume vs
  new run: the bracketed text of the stack's last non-empty line);
  otherwise derive
  `<boardKey lowercased>-<cardNumber>-<type>-<desc>` from the card's own content
  (`boardKey` from `boards-lifecycle`'s Config constants — `get_board`'s `key` where the projection
  carries it, the control-card site-facts `board_key` read live where it does not, so a card on this board mints
  `<boardKey lowercased>-<cardNumber>-<type>-<desc>`; `cardNumber`
  comes from `get_card`, the type from the checked Type item, the desc from
  the card title). The retired hard-coded `cf-` prefix was CuratedForest lineage
  and never matched this board's key (D11). Mixed-prefix stacks are TOLERATED ON
  READ as frozen history — a stack carrying older `cf-…` lines beside new `ad-…`
  lines parses exactly as the rule above says, and no agent rewrites, re-prefixes
  or normalizes a stored value or any existing folder, worktree, branch or
  session name. A slug derived from card content is auto-accepted — it
  never joins the batched round for confirmation; only a slug that cannot be
  derived from card content (an unchecked Type leaves it incomplete) goes to
  the round. EVERY surface is named from the full slug (D10): feature folder
  `<yyyy>-<mm>-<slug>`, worktree `<slug>`, branch `<slug>`, and
  `session_rename` to `<slug>`. The branch named there is minted by
  kickoff's `kickoff-mint-branch.sh` step — citation only; the mechanics
  live in `agents-kickoff`, never here. A rename-skipped run writes its
  stack line as the bare slug — the Resume rule above already parses a
  bare value, so resume keeps working with no sessionID captured.
- **In-work mark** — after the `session_rename` returns the sessionID, mark
  the session in-work per `agents-kickoff` (citation only — the contract,
  its values and its commands live there, never here). The mark is keyed on
  the captured id: a rename-skipped run has no sessionID, writes no mark,
  and records `kickoff.coord_session: null` + reason
  `session-rename-skipped`.
- **No run tag** — run tags are retired for every flavor (cf-90): the
  card-driven and the live-kickoff families mint the run's surfaces from the
  bare slug alike, and the mint mechanics live in `agents-kickoff` —
  citation only, never restated here. STATE.json `kickoff` carries `card`
  (the id) + `slug` + `session_origin` (the claim-once slot record — Config
  constants) + (board runs) `priority: {raw, class}` (the retirement record — `raw` always `null`, class `default` unless a dropdown says otherwise — the Card-driven kickoff priority bullet) and omits/nulls `run_tag`.
  A gated run records its skipped legs as facts, not plausible lies:
  `kickoff.worktree: null` + reason `worktree-creation-skipped`,
  `kickoff.branch` = the observed landing branch (a fact, never a
  requirement), `kickoff.branch_source`, `kickoff.commits: "none"`, and
  `kickoff.coord_session: null` + reason `session-rename-skipped` when the
  rename leg was skipped; such a run's claim comment carries the `unnamed`
  token in its session slot in place of the session link, and its own
  `Sessions`-stack line is the bare slug (the rules above parse both shapes on
  read — records, never rewrites of stored values).
- **claim record** — the run's registration lands in STATE.json
  `kickoff.claim` (schema note: the KEY name is schema-stable — this ticket's
  own STATE.json stays readable by the resume rule — only the VALUE moved
  with the lease retirement). The shape is `{set_id, pipelines, note}`:
  `set_id` holds the `setId` of THIS run's registration row as the
  `pipeline_claim` answer returned it (the C14 registry, not the dead locks
  dir), `pipelines` is `null` or omitted — the `Pipeline:<name>` track set
  died with the leases and nothing derives a claim set anymore (Parallel
  pipeline loops, cited, never restated) — and `note` carries the race or
  takeover context the Human-stops leg records there. Older STATE files
  written under the lease shape stay on disk as frozen history; a resumed
  run reads `kickoff` for the slug and tiers, never for the retired set
  fields, so both shapes are harmless.

## Coord transition read (AD-504 D16) — single home

The `Coord` dropdown was re-minted: labels `PR` / `Commit-only` / `Dependency` now carry new option ids `coord-pr` / `coord-commit-only` / `coord-dependency` on the unchanged field `TJqSSy8QyNxbB4k5Q`. Cards created before the live-board cutover still store the old ids or labels, so every `Coord` READ consults this transition read until the owner read-backs that no card carries an old value; every `Coord` WRITE stamps by label name, resolved live via `list_custom_fields`/`get_custom_field` — never a hardcoded id, old or new. This section is the read's only home: `boards-reconcile` (spawn contract, renovate sweep) and `boards-intake` cite it, never restate its mapping.

| Stored value (old id or old label) | New id / label | Mode |
|---|---|---|
| `coord-board-pr` / `Board PR` | `coord-pr` / `PR` | PR |
| `coord-local` / `Local` | `coord-commit-only` / `Commit-only` | Commit-only |
| `coord-dep-mgr` / `Dep Mgr` | `coord-dependency` / `Dependency` | Dependency |

New ids read directly: `coord-pr` → PR, `coord-commit-only` → Commit-only, `coord-dependency` → Dependency. An unrecognised `Coord` value stops and reports — never guess a mode from a near-match, and never treat a blank field as a mode (a blank `Coord` is an answer of no preference; the spawn brief names the mode the launch resolves, and the creation law below governs cards a run creates).

## Creation law — every card creator sets `Coord` (AD-504 D8)

Every surface that creates a card sets `Coord` at creation, after reuse-before-create — the reuse check runs first and an adopted existing card is never mutated. The mapping: Dependency for dep/renovate cards, Commit-only when the user or launch says no push, otherwise PR. The option is resolved by label name via `list_custom_fields`/`get_custom_field`, never a hardcoded id. This law binds the reconciler's renovate sweep, follow-up and friction card creation, `agent-board` intake, and a coord's no-card intake alike; each surface cites it, never restates the mapping.

## Research-only cards — iterative loop

Trigger: the card's labels include the **Research** board label — read board labels via `get_board` and the card's label ids via `get_card`, matched case-insensitively. The label is the ONLY trigger (D14); the Lifecycle checklist never fires this flow — no Lifecycle item marks a card research-only. The two research-round stages time a NORMAL run's research (the Stage map's rows); on this flow the loop below owns the rounds instead, and a legacy-Research card behaves the same: its checklist only times research.

Research-only cards never go to `agent-plan`/`agent-dev`/`agent-review`. The run:

1. Claim per the Card lifecycle (`move_card` to **Executing** + claim
   comment), then resolve the feature folder exactly as in Card-driven
   kickoff: `<boardKey lowercased>-<cardNumber>-<type>-<desc>` (the `<boardKey lowercased>-<cardNumber>-…`
   form on this board). No `feat` default for an unset
   Type — it joins the round-2 questions.
2. `agent-research` ROUND 1 — launch with the card request, the research
   timing its checklist supplies (a legacy-Research card's rounds mapped
   per the transition rule), and the absolute feature-folder path; the
   summary lands in `RESEARCH.md` there.
3. ONE batched `question` round for the user: refine/direct further
   research — carry every open question from RESEARCH.md.
4. Further research on the answers — continue the SAME `agent-research`
   session via its sessionID so the round-1 context carries.
5. Terminate: the default is at most one follow-up round, then wrap.
   Residual unknowns ride along in the final comment for the human's
   Finished-vs-Rework call — do not spin a second round.
6. Write-back exactly as in Post-plan card write-back (D19): the `Sessions`
   stack read-modify-write of its step 2 — this run's combined
   `[<slug>](<session link>)` line appended per that rule, never a blind
   overwrite — then
   `delete_checklist_item` for every unchecked item of the five checklists.
7. `add_comment` on the card: the research session link — this run's
   `Session origin:` URL, or the RAW session id on UNRESOLVED with the
   fallback recorded in RESULT — plus the merged TLDR
   from RESEARCH.md → `move_card` to **Review** — the agent's
   final destination for research-only runs too; **Finished** stays
   human-owned.

## Grouped-sibling flow

A card sometimes stands for a group of small companion asks its owner wants run together — cf-96's own card is the pattern's first instance. The flow triggers ONLY on the claimed card's **inbound** `related-to` edges: a card that drew a line to the card this run holds is waiting on it, and running the waiters together is the point of the group (from the claim-time preload's `dependencies` list, or `list_board_dependencies` on demand, the companion cards are named). The claimed card's **outbound** `related-to` edges are its own prerequisites — the pickup gate reads those (`boards-pickup` Dependency gate), they are never a grouping trigger. A mutual or cycle-linked pair never groups either — the gate's tie-break reports it, no grouping. `fixes`/`is-fixed-by` edges and `parent_id` lineage are NEVER grouping triggers — follow-up lineage lives in the Follow-up cards section (cited, never restated here). The edges key on card `_id`, never `card_number`.

- **Plan** — the run pulls every sibling's ask into its OWN plan (the plan names each sibling's card `_id` beside the chunk carrying its ask); one plan, one run, one review covers the group.
- **Moves — coord-owned** — at start, right after the run's own claim, the coordinator moves each sibling to **Executing**; at end, once the sibling's ask landed and the final whole-plan review passed, it moves each sibling to **Review** with one summary comment each (which chunk shipped the ask, the commit range). Siblings are moved exactly like the claimed card — by the coord, never by a subagent.
- **Ride the claim** — siblings run under the run's OWN `pipeline_claim`; they are never claimed separately (one session, one card). The pickup walk skips **Executing**, so a grouped sibling can never be double-picked by another run.
- **Dumps** — the run's Card dump covers the group (the Card dump subsection's home rule, cited, never restated): the claimed card is `CARD.yaml`, each sibling `CARD-AD-<cardNumber>.yaml` in the same folder — the subagents see exactly what's on every card of the group.
- **Never disturb the settled** — grouping only pulls cards the pickup walk could itself have taken: candidates in **Test** or **Finished** (human acceptance phase) and cards already in **Executing** when the trigger is read are never grouped or moved — there, membership alone means the card is owned by a run (Card pickup above, cited, never restated).
- **Degrade** — until edges exist on the deployed board surface, a run may group from a plan-enumerated id list instead (the same card `_id`s enumerated in its plan's run-protocol section); this ticket's own first instance ran exactly that way, and the degrade follows the family `tools/list` probe law.

## Variant-run contract (AD-380, Q6)

- **Creation**: NEW card + `parent_id` lineage on the ORIGINAL + `Variant` field (resolved by name from the control-card field roster — never a hard-coded field id) + the configuration change in title/description.
- **Replay**: reads the ORIGINAL's artifact folder (plan + chunks + comments) + the variant card's asks; knobs are prompt-level deltas on the variant card's comment; registers against the VARIANT card (own row, `parent_id` lineage, never the original).
- **Awareness**: agent-board (create/kick off), reconciler roster (select), coord body (contract + card-mapping duty: `related-to` edges to waiting companions) cite it.

## Post-plan card write-back

Right after plan approval (research-only cards do the same immediately before their Ready-for-Review move, D19). The 2026-12-17 roster (AD-296 C04) is no licence here: this section writes the agent-writable `Sessions` stack alone — the conditional `Priority` stamp leg retired with the field — and never a routing dropdown (D15).

1. `list_custom_fields` on the board (title read live from the control-card site facts) → the id of the `Sessions`
   field, resolved by name (the roster law).
2. `set_card_custom_field` (upsert): the server stores the value VERBATIM —
   no server-side append exists — so the stack growth is this skill's
   read-modify-write. Read the field's current value (the `get_card` this
   run already did at claim carries it), then write the `Sessions` field's
   append-only STACK of combined `[<slug>](<session link>)` lines — newest
   LAST, one line per run, the run's MINTED slug (STATE.json `kickoff.slug` —
   never re-derived from the ruled `kickoff.type`, so a resume always resolves)
   as the link text:
   - current value empty/unset → write this run's line
     `[<slug>](<session link>)`;
   - the last line's bracketed text is the same slug as this run's →
     rewrite that line in place (idempotent refresh of the link half — never
     append a duplicate line);
   - a different slug is present → append: write
     `<existing value>\n[<slug>](<session link>)` — never drop or reorder an
     existing line, the stack only gains a final line.
   The `<session link>` half is exactly as the Config constants define it:
   `$(SESSION_URL_BASE)/?session=<sessionID>` when this run's `Session
   origin:` resolved, or the RAW session id when it said UNRESOLVED
   (fallback recorded in RESULT) — never a raw id when an origin resolves,
   never a remembered host. Existing cards' split or duplicated legacy
   values are frozen history — tolerated on read, never rewritten; the
   retired `session` field stays never read, never written. This first
   write-back performs the Config constants consistency check.
3. `delete_checklist_item` for EVERY unchecked item of the Services / Type /
   Model(s) / Lifecycle / Human in the Loop checklists (checklist ids from
   `list_checklists`, item ids from `get_checklist`). The surviving checked
   items are the on-card decision record — the checked Model(s) options ARE
   the routing record (D12), the surviving Lifecycle items the stage record
   this run executes, the surviving Human in the Loop items the stop-point
   record. Both routing shapes are records after this step, dated 2026-12-14
   (cf-259): the surviving Model(s) checks for a card that routed on the
   checklist, the population the dropdowns carry for a card that routed on the
   fields — and the write-back TOUCHES NEITHER, so a card's routing answer
   survives the run whichever shape it arrived in.

## Follow-up cards

Cards often defer work — "we'll need a follow-up card for the mechanics of X". **What triggers the creation is the request, not a card bit:** a run creates follow-up cards when the card's own text or the owner's direction names deferred work, and creates none when nothing does. Since the 2026-12-06 vocabulary ruling dropped `Follow-up cards created` from the Lifecycle checklist, there is no stage gate on this section — an owner sentence in the description ("make a related follow-up card") is the ask and outranks silence. When the ask is there, the coordinator creates the cards itself, under this protocol:

- **Timing** — after the post-research stage and before the `Initial Deployment` stage (the Stage map's `Initial Deployment` row): every deferred card is on the board before this run's implementation work starts, and whoever picks it up later reads a complete parent record.
- **Destination** — EVERY follow-up/ledger card lands in the **Inbox** list of the **Backlog** swimlane — never Review, never Low Priority. **One named exception (AD-298, owner-directed):** the reconciler's renovate-PR cards — created by the Reconcile section's renovate sweep, not by a follow-up ask — land in **Low Priority** instead of Inbox, because coord pickup IS the consumption mechanism there (no gating label; the created cards self-describe the work). The follow-up protocol's non-essentials do NOT transfer: no `parent_id` and no lineage edge (the origin is a PR, not a card — the lineage rides in the description text), no label inheritance (a PR has no labels to inherit), no Timing gate (a tick has no post-research stage). What DOES bind: the Creation law, the head-insert position, the always-link rule, the per-leg probe+degrade and, for update-processing cards, the AD-308 stamp leg. Inbox postdates every prefetched board block: re-resolve its id via `list_lists` at use time (the block is a snapshot, never a freeze). The destination keeps the old non-intake guarantee by location: Inbox lives in the Backlog swimlane, which the pickup walk never visits, so follow-up cards queue for the owner instead of entering auto-pickup. A card created into Inbox lands at its **head** — newest first, the `wekan-mcp` skill's `create_card` `position` default, cited not restated — on a build carrying it, so the owner reads the freshest follow-up at the top of the list, and the location law above is what keeps that list out of auto-pickup either way.
- **Parent-label inheritance** — a follow-up card carries EVERY label of its parent EXCEPT `Research`: the research-only flow shape must not leak onto work cards; every other label (`Pipeline:`, `Provider:`) carries over.
- **Mechanics** — one sequence: `create_card` → labels → the `fixes` lineage edge → the `Coord` stamp (the Creation law above: Dependency for dep/renovate, Commit-only when the user/launch says no push, otherwise PR; option resolved by label name, never a hardcoded id) → the update-processing stamp (AD-308: only when the card processes an update — `Interactive` = `None` + `Model Map` = `Easy`, option ids read live by name, per-leg probe+degrade like every other leg) the checklist answers (the optional `Priority` stamp leg retired with the field, AD-296 C04); each leg carries its own probe and degrade, so one unavailable tool never blocks the card's creation. `create_card` with the title, a description quoting the parent card and the deferred ask, the parent's swimlane, and `parent_id` set to the parent card's `_id`; lineage is the ruled pair — `parent_id` **and** a `fixes` edge drawn from the child to the parent at creation, its leg below. Labels: when the deployed build carries `set_card_labels` (probe `tools/list` once, same law as the preload consumer), apply the parent's minus-`Research` label set with one `set_card_labels(board_id, [new card id], add_label_ids=…)` call right after creating the card — this retires AD-74's ledger round-trip. Creation-time Research flag (owner directive 2026-12-18; `boards-pickup`'s label-doctrine carve-out, cited there): a research-directed or investigative card gets the same one-call shape — `RESEARCH_LABEL`'s id resolved at runtime (preload block / `get_board`), one `set_card_labels(board_id, [new card id], add_label_ids=[…])` call; a predating build keeps the same "labels to apply" degrade plus a RESULT note, never a stall. Additive — never fights the minus-`Research` rule above. Until that pin bump ships (the C10 deploy chain), keep the pre-deploy degrade: list the same labels as a "labels to apply" line in the card body and cite the existing label-tool ledger card so the owner applies them by hand. Either way, the minus-`Research` rule above IS the label set — what the call applies and what the line asks for are the same list. The edge leg: `add_card_dependency` **called on the child card** (the new card), target the parent's `_id`, type `fixes` — the stored source is then the follow-up, exactly what C06's direction law calls the dependent (the tool's own contract is the `wekan-mcp` skill's — cited, never restated here). `fixes` is **not** a gating type and **not** a grouping trigger — the pickup gate reads `related-to` alone (the Dependency gate above) — so a follow-up never blocks or pulls its parent and no new gate hides in the pair. `parent_id` is not displaced: it stays the representation the claim-time block reads for inherited checklist answers, and the edge is additive context for humans and the dependency lists; this supersedes cf-96's OQ1 batched-round single-representation ruling (owner OQ13, 2026-11-11 → D25). The add is an UPSERT (same contract cite), so re-running the protocol refreshes the edge instead of duplicating it. Its degrade rides the same law as the labels leg: probe `tools/list` once; `add_card_dependency` absent, or the call failed after its one retry ⇒ the card still lands with its `parent_id`, the body carries a `depends: <parent _id> fixes` line for the owner, and RESULT notes the degrade — never a stall, never a half-created card. Checklists and their ticks follow the **Board facts** Creation law (cited, never restated): NEVER `add_checklist` on a card you create, and reach for `default_checked` or `toggle_checklist_item` only for an answer the user asked for on this card — an all-blank answer set is a valid card, and kickoff routes it from the defaults.

Creating these cards is not a run: the creating session claims nothing, moves nothing, and sets no fields beyond the cards it creates — every later move out of Inbox is the owner's alone. Gate ownership rides with the creator: when the intake assistant (the Intake assistant and skill packs section below) creates a follow-up card, the four intake gates are the ASSISTANT's, not the coord's — one cross-reference line so the two texts never drift.

## Friction follow-up (board override)

On `agent-coord` board runs, `agents-role-coord` step 11 keeps its shape — the two questions (the items, then the mode) and the five modes (`Inbox card` / `new session` / `current session` / `plan only` / `none`: check nothing → stop) — but the family's preference flips: an open item normally lands on the board rather than in a new planning session. The two-question budget and the `current session` bound are the role contract's — step 11 is their authority, cited here and never restated — and every mode is asked, never inferred.

- **Inbox card** — the recommended mode on this family. Create one card per checked item with `create_card` into the **Inbox** list of the **Backlog** swimlane — the id re-resolved via `list_lists` exactly as in Follow-up cards above (title stating the fix, description quoting the full `FRICTION.md` line plus its ticket/chunk context). The Creation law's `Coord` stamp applies at creation too (Dependency for dep/renovate, Commit-only when the user/launch says no push, otherwise PR; resolved by label name). Inbox is the destination by design: these cards are records awaiting the owner's call, NOT auto-pickup intake — the pickup walk never visits the Backlog swimlane where Inbox lives, so a card can only re-enter the pipeline when the owner moves it to Rework (and if the closing session already shipped the fix, the card simply documents it for acceptance). Lineage follows the Follow-up cards pair above: `parent_id` and the child→parent `fixes` edge land on a friction card only when the item names a parent card's `_id` — a genuinely parentless Inbox card carries neither.
- **new session** — a fresh `agent-plan` session plans the fix as its own ticket, exactly as on a plain run; on this family it is the owner's explicit answer, never the default.
- **current session** — worked inside this run, and only inside the bound `agents-role-coord` step 11 states for that mode (cite; this section does not restate it).
- **plan only** — `agent-plan` writes the item's plan file and no chunk work follows; the actor and the complete-folder shape are `agents-role-coord` step 11's (cite; not restated here).
- **none** — check nothing → stop; the item stays `open` in `FRICTION.md` for the owner.

The **boards-lifecycle** Creation law governs a friction card as it governs any card this family creates — do NOT `add_checklist` (the createCard rule already added the five sets; the duplicates are not agent-removable), and tick no item the owner did not ask for on this card. This is not a run: the closing session claims nothing, moves nothing off Inbox, and sets no fields beyond the card's own — every subsequent card move is the owner's alone.

## Board facts — custom fields

- Custom fields: exactly SIXTEEN board-level fields on the agent-facing roster — `Sessions` (text, carrying the combined `[<slug>](<session link>)` link value) and `PRs` (text) are the two an agent writes, `Variant` (text) is board-side, and the thirteen owner-set routing dropdowns (`Model Map`, the nine cells `Model: coord`, `Model: explore`, `Model: research`, `Model: plan`, `Model: test`, `Model: code`, `Model: review-chunk`, `Model: review-full`, `Model: deploy`, `Interactive`, `Parallel Sessions`, `Coord`) are the `CUSTOM_FIELD_SPEC` roster in `scripts/provision-board.py`, named by reference there and never retyped here; all sixteen resolve by name with `list_custom_fields`. Dated 2026-12-19 (AD-377 C02, owner Q2/Q3): the roster restructure — `Model Map` carries Default/Easy/Hard/Fast, the nine `Model:` cells the ten-option list ending Medium then Fast, and `Coord` + `Variant` joined as the board-side-born pair. `Coord` now selects the spawned `agent-coord`'s mode (PR / Commit-only / Dependency), not its agent; its live option ids are the AD-504 D16 mints `coord-pr` / `coord-commit-only` / `coord-dependency`, and pre-cutover values are consumed through the Coord transition read above (single home) — never a hardcoded id on a write. At claim, `get_card_details` is the value source for every one of them: its `custom_fields` dict (`{field name: raw value}`) carries `Sessions`, `PRs`, `Variant` and each dropdown in the same read that carries the labels with names, every checklist, the dependency lines and the comment thread — no second read for a field. A dropdown's stored value is the OPTION ID, not its label (live read-back 2026-12-14, cf-259 C02); the Card-driven kickoff bullet names the resolution step. A blank or unset field is an answer, not a gap: consume it as no preference and never mutate the card to fill it in. Dated 2026-12-18 (AD-308, owner directive): cards an agent CREATES for update processing (the reconcile sweep's renovate cards, dependency-update follow-ups) carry the creation defaults `Interactive` = `None` + `Model Map` = `Easy` — creation carrying defaults (the Creation law's own shape), never a mutation of an existing card's fields. Dated 2026-12-17 (AD-296 C04, owner Q7/Q9): the serving-class NUMBER field and the provider dropdown FIELD are retired — the serving-class input is INHERITED BY the `Model Map` + `Model: <role>` dropdowns (`agents-models` owns the class intake; it modifies how the resolved model is served — the background leg moves engine, never model family — and never picks a model), and per-card provider routing keeps riding the `Provider:` LABELS. The legacy `session` field may linger on the live board but is retired: never read, never written (its board-level removal is human-owned). There is no `models` custom field — model routing is a dropdown value or the Model(s) checklist, never a field named for a model. Nor a `pipeline` field — that route was retired with D19: pipeline identity is LABELS, never a field.
  Dated retirement (2026-12-14, cf-259 Q4/Q11): the carve-out that read "exactly TWO board-level fields" and rested ALL model routing on the checklist alone describes the board the pipeline had THEN. The routing fields exist now; the Model(s) CHECKLIST stays live and four-item through the transition (D14) as the fallback the dropdowns fall to, so an in-flight card routes exactly as it did.
